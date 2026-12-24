import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/social.dart';
import '../core/i18n.dart';
import '../game/engine/engine.dart';
import '../game/engine/social.dart';
import '../game/model/game_state.dart';
import '../services/chat_data.dart';
import '../services/club_data.dart';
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
    this.league,
    this.clan,
    this.clanKnown = false,
    this.helpSeen = const {},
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

  /// The week's league; null until the server answered once.
  final LeagueInfo? league;

  /// Null without one, or while not [clanKnown].
  final ClanInfo? clan;
  final bool clanKnown;

  /// Clanmates' requests already looked at: no dot for them any more.
  final Set<String> helpSeen;

  /// The last call got no answer.
  final bool offline;

  /// Players (or 'name', 'code') with a call on its way: their buttons
  /// wait.
  final Set<String> busy;

  /// Something in each tab waits for a tap.
  int get friendsCount => gifts.length + asking.length;
  bool get friendsDot => friendsCount > 0;
  bool get clanDot {
    final c = clan;
    if (c == null) return false;
    final id = me?.uid ?? '';
    return c.asking.isNotEmpty ||
        c.chest.canOpen(id) ||
        (c.last?.canOpen(id, last: true) ?? false);
  }

  /// Clanmates' new requests the player has something for.
  bool helpDot(GameState g) => canHelp(g).any((h) => !helpSeen.contains(h.id));

  Iterable<ClanHelp> canHelp(GameState g) => (clan?.help ?? const []).where(
    (h) =>
        h.uid != me?.uid &&
        h.gave < 2 &&
        h.got < h.need &&
        (SocialRules.has(g, h.item) ?? 0) > 0,
  );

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
    LeagueInfo? league,
    ClanInfo? Function()? clan,
    Set<String>? helpSeen,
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
    league: league ?? this.league,
    clan: clan == null ? this.clan : clan(),
    clanKnown: clanKnown || clan != null,
    helpSeen: helpSeen ?? this.helpSeen,
    offline: offline ?? this.offline,
    busy: busy ?? this.busy,
  );
}

final socialProvider = NotifierProvider<SocialController, SocialModel>(
  SocialController.new,
);

/// What waits on the social side: how many things among friends, and
/// whether the clan has something (for the map, the Journal and the tabs).
final socialDotsProvider = Provider<({int friends, bool clan})>((ref) {
  final s = ref.watch(socialProvider);
  final help = ref.watch(
    gameProvider.select((m) => m.game != null && s.helpDot(m.game!)),
  );
  return (friends: s.friendsCount, clan: s.clanDot || help);
});

class SocialController extends Notifier<SocialModel> {
  late Services _s;
  Timer? _pings;
  bool _disposed = false;
  int _touches = -1;
  Future<void>? _sync;

  /// The account is being deleted: any other call after that one would sign
  /// in again and make a new account.
  bool _leaving = false;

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
    if (_leaving && action != 'deleteMe') return null;
    try {
      final r = await _s.social.call(action, data);
      if (_disposed || (_leaving && action != 'deleteMe')) return null;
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
    if (!Social.on || _disposed || _save == null || _save!.social.left) {
      return Future.value();
    }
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
    await score();
    await _sendTown();
    await _sendAddress();
    await refresh();
    await refreshClan();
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
    if (!Social.on || _disposed || _save == null || _save!.social.left) return;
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
    if (!always) await score();
  }

  // -------------------------------------------------------------- league

  Map<String, int>? _scored;

  /// Reports what was done by hand; the server turns the news into points.
  /// Quiet while nothing changed (the screen asks anew with [always]).
  Future<void> score({bool always = false}) async {
    if (!Social.on || _disposed || _save == null || _save!.social.left) return;
    final deeds = SocialRules.deeds(_save!);
    if (!always && state.league != null && mapEquals(deeds, _scored)) return;
    final before = state.league?.points ?? 0;
    final league = LeagueInfo.fromJson(await _ask('score', {'totals': deeds}));
    if (league == null) return;
    _scored = deeds;
    state = state.copyWith(league: league);
    final ends = league.points > 0 ? league.endsAt.millisecondsSinceEpoch : 0;
    if (ends != _save?.social.leagueEnds) {
      await _game.social(
        (g) => g.copyWith(social: g.social.copyWith(leagueEnds: ends)),
      );
    }
    if (league.points > before && state.clan != null) await refreshClan();
  }

  // --------------------------------------------------------------- clans

  Future<void> refreshClan() async {
    final raw = await _ask('clan');
    if (raw == null) return;
    final clan = ClanInfo.fromJson(raw);
    state = state.copyWith(clan: () => clan);
    await _game.social((g) => SocialRules.clanLevel(g, clan?.level ?? 0));
  }

  /// The player looked at the clan: its requests need no dot any more.
  void sawHelp() {
    final ids = {for (final h in state.clan?.help ?? const <ClanHelp>[]) h.id};
    if (_disposed || setEquals(ids, state.helpSeen)) return;
    state = state.copyWith(helpSeen: ids);
  }

  /// Clans to choose from; null without an answer.
  Future<List<ClanLine>?> findClans([String words = '']) async {
    final r = await _ask('clans', {'words': words, 'lang': _lang});
    return r is List ? ClanLine.list(r) : null;
  }

  static String get _lang => I18n.language.split('_').first;

  static String _joinWords(Object? reason) => switch (reason) {
    'full' => 'This clan is full',
    'closed' => 'This clan takes nobody in',
    'dawns' => 'They want to see more Dawns first',
    'asked' => 'You asked them already',
    'in-clan' => 'You are in a clan already',
    _ => 'This clan is gone',
  };

  Future<String?> joinClan(String id) => _join('joinClan', {'id': id});
  Future<String?> quickJoin() => _join('quickJoin', {'lang': _lang});

  Future<String?> _join(String action, Map<String, Object?> data) =>
      _busy('clan', () async {
        final r = await _ask(action, data);
        if (r is! Map) return noServer;
        if (r['ok'] != true) return _joinWords(r['reason']);
        if (r['joined'] == true) {
          await refreshClan();
          final name = state.clan?.name;
          if (name != null) _game.say(tr('Welcome to {0}!', [name]));
        } else {
          _game.say('You asked to join. They will answer soon.');
        }
        return null;
      });

  /// Makes a clan ([name] given), or changes the player's own.
  Future<String?> saveClan({
    String? name,
    required String about,
    required Emblem emblem,
    required ClanKind kind,
    required int minDawns,
  }) => _busy('clan', () async {
    final r = await _ask(name == null ? 'editClan' : 'makeClan', {
      'name': ?name,
      'about': about,
      'emblem': emblem.toJson(),
      'kind': kind.name,
      'minDawns': minDawns,
      'lang': _lang,
    });
    if (r is! Map) return noServer;
    if (r['ok'] != true) {
      return switch (r['reason']) {
        'too-short' => tr('At least {0} letters', [Social.nameMin]),
        'too-long' => tr('At most {0} letters', [Social.nameMax]),
        'letters' => 'Letters and numbers only',
        'taken' => 'Another clan has this name',
        'dawn' => 'Reach your first Dawn to start a clan',
        'about' => 'Please change the description',
        'in-clan' => _joinWords('in-clan'),
        'no' => 'Only the leader can do this',
        _ => 'Please pick another name',
      };
    }
    await refreshClan();
    return null;
  });

  /// Everything a member or leader does to the clan, then a fresh look.
  Future<void> _clan(String action, [Map<String, Object?> data = const {}]) =>
      _busy('clan', () async {
        final r = await _ask(action, data);
        if (r == null) {
          _game.say(noServer);
          return null;
        }
        if (r is Map && r['ok'] != true) {
          _game.say(switch (r['reason']) {
            'full' => _joinWords('full'),
            'enough' => 'Three co-leaders are the most',
            'too-soon' => 'You asked not long ago',
            'nothing' => 'The chest is still filling',
            _ => 'That did not work. Look again.',
          });
        }
        await refreshClan();
        return null;
      });

  Future<void> leaveClan() => _clan('leaveClan');
  Future<void> clanAnswer(String uid, {required bool yes}) =>
      _clan('clanAnswer', {'uid': uid, 'yes': yes});
  Future<void> clanRemove(String uid) => _clan('clanRemove', {'uid': uid});
  Future<void> clanRole(String uid, ClanRole role) =>
      _clan('clanRole', {'uid': uid, 'role': role.name});
  Future<void> askHelp(String item) => _clan('askHelp', {'item': item});

  Future<void> openChest({bool last = false}) async {
    await _clan('openChest', {'last': last});
    await collect();
  }

  /// Gives one of the player's own to a clanmate.
  Future<void> giveHelp(ClanHelp h) => _busy('clan', () async {
    if ((SocialRules.has(_save!, h.item) ?? 0) < 1) {
      _game.say('You have none to give');
      return null;
    }
    final r = await _ask('giveHelp', {'id': h.id});
    if (r == null) {
      _game.say(noServer);
      return null;
    }
    if (r is Map && r['ok'] == true) {
      await _game.social((g) => SocialRules.addMaterial(g, h.item, -1));
      if (_disposed) return null;
      state = state.copyWith(kindness: _int(r['kindness']));
      _game.say('Given! You earned a Kindness token.');
    }
    await refreshClan();
    return null;
  });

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
    for (final i in items) {
      if (i.kind == 'league') {
        return i.zone == 'up'
            ? tr('Dream League: you moved up! +{0} stars', [i.stars])
            : tr('Dream League: place {0}, +{1} stars', [i.place, i.stars]);
      }
    }
    if (items.any((i) => i.kind == 'chest')) {
      return tr('The clan chest: +{0} stars', [stars]);
    }
    final helper = items.where((i) => i.kind == 'help').firstOrNull;
    if (helper != null) return tr('{0} helped you!', [helper.from]);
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

  // ---------------------------------------------------- chat, safety

  Future<ChatView?> readRoom(ChatRoom room) async {
    final v = ChatView.fromJson(await _ask('chat', {'room': room.name}));
    final mine = _save?.social;
    final known = v == null || v.rules || (v.shut != null && v.shut != 'rules');
    if (known || mine == null || !mine.rules) {
      return v;
    }
    // Accepted on this save, but the server doesn't know (a new phone).
    await acceptRules(young: mine.young);
    return ChatView.fromJson(await _ask('chat', {'room': room.name}));
  }

  /// Says one thing; null when it is out, else what to tell the player.
  Future<String?> say(
    ChatRoom room, {
    String? text,
    String? phrase,
    String? sticker,
  }) => _busy('chat', () async {
    final r = await _ask('say', {
      'room': room.name,
      'text': ?text,
      'phrase': ?phrase,
      'sticker': ?sticker,
    });
    if (r is! Map) return noServer;
    if (r['ok'] == true) return null;
    final wait = _int(r['wait']);
    return switch (r['reason']) {
      'too-soon' when wait > 60000 => 'That’s a lot of talking! Take a break.',
      'too-soon' => tr('Again in {0} s', [(wait / 1000).ceil()]),
      'muted' => 'You can’t type for now. Phrases still work.',
      'too-long' => tr('At most {0} letters', [Social.textMax]),
      'rules' => 'Please read the rules first',
      'young' || 'closed' || 'new' => 'This room is closed for you',
      'contact' => 'No links, numbers or addresses here',
      'words' => 'Please keep it kind',
      'same' => 'You just said that',
      'empty' => null,
      _ => 'That message wasn’t sent',
    };
  });

  /// The rules were accepted, and the age question answered.
  Future<bool> acceptRules({required bool young}) async {
    // "Under 16" stays, also after the account was deleted and made anew.
    final still = young || (_save?.social.young ?? false);
    final r = await _ask('chatRules', {'young': still});
    if (r is! Map || r['ok'] != true) {
      _game.say(noServer);
      return false;
    }
    await _game.social((g) => SocialRules.rules(g, young: young));
    return true;
  }

  /// [about] is {room, id}, {uid} or {clan}.
  Future<bool> report(Map<String, Object?> about, String why) async {
    final r = await _ask('report', {...about, 'why': why});
    if (_disposed) return false;
    final ok = r is Map && r['ok'] == true;
    _game.say(
      ok
          ? 'Thank you. We will look at it.'
          : r is Map && r['reason'] == 'enough'
          ? 'That’s enough reports for today'
          : r is Map
          ? 'It is gone already'
          : noServer,
    );
    return ok;
  }

  /// Everything about the player leaves the server.
  Future<bool> deleteAccount() async {
    if (_leaving) return false;
    _leaving = true;
    try {
      // What is on its way arrives first; it says nothing more after that.
      await _sync;
      return await _deleteAccount();
    } finally {
      _leaving = false;
    }
  }

  Future<bool> _deleteAccount() async {
    final r = await _ask('deleteMe');
    if (r is! Map || r['ok'] != true) {
      _game.say(noServer);
      return false;
    }
    if (_save?.settings.notifyFriends ?? false) await _s.push.forget();
    _addressSent = null;
    await _s.social.forget();
    if (_disposed) return false;
    _pings?.cancel();
    _scored = null;
    _townSent = null;
    _townText = '';
    state = const SocialModel();
    await _game.social(SocialRules.left);
    return true;
  }

  Future<void> startAnew() async {
    await _game.social(SocialRules.startAnew);
    onResume();
  }

  // ------------------------------------------------------ notifications

  String? _addressSent;

  bool get canNotify => _s.push.supported && _s.nudges.supported;

  /// Friend requests and gifts as notifications. Android is asked first.
  Future<void> setNotify(bool on) async {
    await _game.setNudges((s) => s.copyWith(notifyFriends: on));
    if (_disposed || _save?.settings.notifyFriends != on) return;
    if (on) return _sendAddress();
    _addressSent = null;
    await _ask('pushTo', {'fid': null});
    await _s.push.forget();
  }

  /// Once after each start: addresses change now and then.
  Future<void> _sendAddress() async {
    if (!(_save?.settings.notifyFriends ?? false) || _save!.social.left) return;
    final address = await _s.push.address();
    if (_disposed || address == null || address == _addressSent) return;
    final r = await _ask('pushTo', {
      'fid': address,
      'offset': _game.now.timeZoneOffset.inMinutes,
    });
    if (r is Map && r['ok'] == true) _addressSent = address;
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
