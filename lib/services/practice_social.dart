import '../config/social.dart';
import 'social_service.dart';

/// A small stand-in for the social server, with the same answers
/// (functions/src/social.ts), kept in memory. Tests use it, and test
/// builds without a server, where a few Dreamfolk play the friends: the
/// screens say so, nobody is passed off as a person.
class PracticeSocial implements SocialService {
  /// The clock (tests set their own).
  DateTime Function() now = DateTime.now;

  PracticeSocial({
    this.online = true,
    Map<String, PlayerCard>? people,
    Set<String>? friends,
    Set<String>? asking,
  }) : people = people ?? dreamfolk(),
       friends = friends ?? {'df_minna', 'df_oru'},
       asking = asking ?? {'df_tilly'};

  /// What the real server pays (functions/src/league.ts): the page names
  /// these numbers too.
  static const _pays = {
    'missions': 10,
    'orders': 8,
    'dives': 8,
    'trips': 4,
    'harvests': 6,
    'caravans': 8,
  };

  bool online;
  static const String myCode = 'DREAM-ME42';

  /// Everybody else, by id. A person's code is DREAM- and the end of it.
  final Map<String, PlayerCard> people;
  final Set<String> friends;
  final Set<String> asking;
  final Set<String> asked = {};
  final Set<String> blocked = {};
  final List<Map<String, Object?>> inbox = [];
  final List<Map<String, Object?>> invited = [];

  String name = 'Sleepy Otter 214';
  int renames = 0;
  String? inviter;
  Map<String, Object?> hello = const {};

  /// What each friend was given today, points, and the towns.
  final Map<String, int> points = {'df_oru': 20, 'df_minna': 7};
  final Set<String> gifted = {};
  final Set<String> watered = {};
  final Set<String> sparkled = {};
  final Map<String, String> towns = {};
  final List<Map<String, Object?>> visitors = [
    {
      'uid': 'df_minna',
      'name': 'Minna Moondust',
      'avatar': 'cap_rose',
      'did': 'sparkle',
    },
  ];
  String? myTown;
  int kindness = 12;
  final Set<String> owned = {};

  /// The clan the player is in, as [ClanInfo] reads it, and the others.
  Map<String, Object?>? clan;
  final List<Map<String, Object?>> clans = [
    {
      'id': 'quiet_owls',
      'name': 'Quiet Owls',
      'about': 'Early to bed, late to rise.',
      'emblem': {'shape': 5, 'color': 4, 'back': 3},
      'kind': 'open',
      'minDawns': 0,
      'official': false,
      'count': 12,
      'level': 2,
    },
    {
      'id': 'tide_folk',
      'name': 'Tide Folk',
      'about': 'We dive every day.',
      'emblem': {'shape': 1, 'color': 0, 'back': 6},
      'kind': 'ask',
      'minDawns': 5,
      'official': false,
      'count': 27,
      'level': 4,
    },
    {
      'id': 'house_moon',
      'name': 'Moon Lodge',
      'about': 'Luma keeps a warm place for everyone.',
      'emblem': {'shape': 0, 'color': 4, 'back': 3},
      'kind': 'open',
      'minDawns': 0,
      'official': true,
      'count': 8,
      'level': 1,
    },
  ];
  int leaguePoints = 0;
  int leagueTier = 1;
  Map<Object?, Object?>? _deeds;

  /// More Dreamfolk, so that a clan has as many members as the list says.
  static const List<(String, int)> _crowd = [
    ('Nell Nightingale', 240),
    ('Koto Cloud', 205),
    ('Wendel Woolly', 180),
    ('Ila Inkwell', 160),
    ('Dov Drowsy', 140),
    ('Mira Mothwing', 120),
    ('Juno Jarlight', 95),
    ('Tamsin Teacup', 70),
    ('Ollo Otterby', 45),
    ('Fenna Featherbed', 15),
  ];

  static final Map<String, PlayerCard> _crowdCards = {
    for (final (i, (name, _)) in _crowd.indexed)
      'df_crowd_$i': PlayerCard(
        uid: 'df_crowd_$i',
        name: name,
        avatar: Social.avatars.keys.elementAt(i % Social.avatars.length),
        town: 900 - i * 80,
        dawns: 24 - i * 2,
        islands: i < 3 ? 2 : 1,
        away: i ~/ 3,
      ),
  };

  PlayerCard? _who(Object? uid) => people[uid] ?? _crowdCards[uid];

  Map<String, Object?> _clanOf(Map<String, Object?> line, String role) {
    final others = role == 'leader' ? 0 : line['count']! as int;
    final members = <Map<String, Object?>>[
      if (others > 0 && line['official'] != true)
        {..._json(people['df_oru']!), 'role': 'leader', 'points': 310},
      if (others > 0)
        {..._json(people['df_minna']!), 'role': 'member', 'points': 90},
    ];
    for (final (i, card) in _crowdCards.values.indexed) {
      if (members.length >= others) break;
      members.add({..._json(card), 'role': 'member', 'points': _crowd[i].$2});
    }
    members
      ..add({'uid': 'me', 'name': name, 'role': role, 'points': 120})
      ..sort((a, b) => (b['points']! as int).compareTo(a['points']! as int));
    final points = members.fold(0, (sum, m) => sum + (m['points']! as int));
    final goals = [
      for (final g in const [50, 130, 260]) g * members.length,
    ];
    return {
      ...line,
      'role': role,
      'xp': line['level'] == 1 ? 2 : 4,
      'next': line['level'] == 1 ? 3 : 9,
      'members': members,
      'asking': const <Object?>[],
      'chest': {
        'points': points,
        'goals': goals,
        'tiers': goals.where((g) => points >= g).length,
        'mine': 120,
        'taken': <Object?>[],
        'top': [for (final m in members.take(3)) m['uid']],
      },
      'last': null,
      'help': <Map<String, Object?>>[
        if (role != 'leader')
          {
            'id': 'help-minna',
            'uid': 'df_minna',
            'name': 'Minna Moondust',
            'item': 'pearl',
            'need': 5,
            'got': 2,
            'gave': 0,
          },
      ],
    };
  }

  Map<String, Object?> _league() {
    final rows = <Map<String, Object?>>[
      if (leaguePoints > 0)
        {'name': name, 'points': leaguePoints, 'me': true, 'zone': 'stay'},
      for (final (i, p) in people.values.indexed)
        {
          'name': p.name,
          'avatar': p.avatar,
          'points': 260 - i * 60,
          'folk': true,
          'zone': 'stay',
        },
    ]..sort((a, b) => (b['points']! as int).compareTo(a['points']! as int));
    for (final r in rows) {
      if (r['me'] == true && leaguePoints >= 112) r['zone'] = 'up';
    }
    return {
      'tier': leagueTier,
      'endsAt': now().add(const Duration(days: 3)).millisecondsSinceEpoch,
      'rows': leaguePoints > 0 ? rows : const <Object?>[],
      'points': leaguePoints,
      'today': leaguePoints,
      'dayCap': 240,
      'toMoveUp': 112,
    };
  }

  final Map<String, List<Map<String, Object?>>> rooms = {
    'global': [
      {
        'id': 'g1',
        'uid': 'df_minna',
        'name': 'Minna Moondust',
        'avatar': 'cap_rose',
        'text': 'My Dream Tree is glowing tonight!',
      },
      {
        'id': 'g2',
        'uid': 'df_bram',
        'name': 'Bram Lampkeeper',
        'avatar': 'cap_sun',
        'phrase': 'luck',
      },
      {
        'id': 'g3',
        'uid': 'df_oru',
        'name': 'Oru the Owl',
        'avatar': 'cap_plum',
        'sticker': 'moon',
      },
    ],
    'clan': [
      {
        'id': 'c1',
        'uid': 'df_oru',
        'name': 'Oru the Owl',
        'avatar': 'cap_plum',
        'phrase': 'chest',
      },
    ],
  };
  bool rules = false;
  bool young = false;
  int mutedUntil = 0;
  bool deleted = false;

  /// Where notifications would go.
  String? pushTo;
  final List<Map<String, Object?>> reports = [];

  @override
  Future<void> forget() async {}

  /// Every action asked for, in order.
  final List<String> calls = [];

  static Map<String, PlayerCard> dreamfolk() => {
    for (final c in const [
      PlayerCard(
        uid: 'df_minna',
        name: 'Minna Moondust',
        avatar: 'cap_rose',
        town: 320,
        dawns: 9,
        islands: 1,
        badge: 1,
      ),
      PlayerCard(
        uid: 'df_oru',
        name: 'Oru the Owl',
        avatar: 'cap_plum',
        town: 1250,
        dawns: 41,
        islands: 3,
        away: 2,
      ),
      PlayerCard(
        uid: 'df_tilly',
        name: 'Tilly Tidepool',
        avatar: 'cap_teal',
        town: 90,
        dawns: 2,
      ),
      PlayerCard(
        uid: 'df_bram',
        name: 'Bram Lampkeeper',
        avatar: 'cap_sun',
        town: 610,
        dawns: 17,
        islands: 2,
        away: 9,
      ),
    ])
      c.uid: c,
  };

  /// The code of one of the [people].
  static String codeOf(String uid) =>
      'DREAM-${uid.split('_').last.toUpperCase()}';

  static Map<String, Object?> _json(PlayerCard c) => {
    'uid': c.uid,
    'name': c.name,
    'avatar': c.avatar,
    'town': c.town,
    'dawns': c.dawns,
    'islands': c.islands,
    'showcase': c.showcase,
    'badge': c.badge,
    'away': c.away,
  };

  List<Object?> _cards(Set<String> ids) => [
    for (final id in ids)
      if (_who(id) case final c?) _json(c),
  ];

  static final _contact = RegExp(
    r'@|https?:|www\.|\.(com|net|org|in|io|gg)\b|(\d[ -]?){7,}',
    caseSensitive: false,
  );

  Map<String, Object?> _no(String reason) => {'ok': false, 'reason': reason};

  @override
  Future<Object?> call(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    if (!online) throw const OfflineException();
    calls.add(action);
    final uid = data['uid'];
    switch (action) {
      case 'hello':
        hello = data;
        return {
          'me': {...data, 'uid': 'me', 'name': name, 'code': myCode},
          'nameIsFree': renames == 0,
        };
      case 'setName':
        final wanted = '${data['name']}'.trim();
        if (wanted.length < Social.nameMin) return _no('too-short');
        if (wanted.length > Social.nameMax) return _no('too-long');
        if (wanted == 'Luma') return _no('not-allowed');
        if (wanted == name) return {'ok': true, 'name': name, 'wasFree': true};
        name = wanted;
        return {'ok': true, 'name': name, 'wasFree': renames++ == 0};
      case 'friends':
        return {
          'friends': [
            for (final id in friends)
              if (_who(id) case final c?)
                {
                  ..._json(c),
                  'points': points[id] ?? 0,
                  'gift': !gifted.contains(id),
                  'water': !watered.contains(id),
                },
          ],
          'kindness': kindness,
          'owned': [...owned],
          'asking': _cards(asking),
          'asked': _cards(asked),
          'blocked': _cards(blocked),
        };
      case 'addByCode':
        if (data['code'] == myCode) return _no('own-code');
        for (final id in people.keys) {
          if (codeOf(id) == data['code']) return _ask(id);
        }
        return _no('invalid');
      case 'addPlayer':
        return _who(uid) != null ? _ask('$uid') : _no('invalid');
      case 'answer':
        if (!asking.remove(uid)) return _no('gone');
        if (data['yes'] == true) friends.add('$uid');
        return {'ok': true, 'friends': data['yes'] == true};
      case 'removeFriend' || 'block':
        for (final l in [friends, asking, asked]) {
          l.remove(uid);
        }
        if (action == 'block') blocked.add('$uid');
        return {'ok': true};
      case 'unblock':
        blocked.remove(uid);
        return {'ok': true};
      case 'applyInvite':
        if (data['code'] == myCode) return _no('own-code');
        for (final e in people.entries) {
          if (codeOf(e.key) != data['code']) continue;
          if (inviter != null && inviter != e.key) {
            return _no('already-applied');
          }
          inviter = e.key;
          friends.add(e.key);
          return {'ok': true, 'inviter': _json(e.value)};
        }
        return _no('invalid');
      case 'ping':
        return {'minutes': 0, 'played': 0, 'inbox': inbox.length};
      case 'invited':
        return invited;
      case 'inbox':
        return [...inbox];
      case 'taken':
        final ids = data['ids'];
        inbox.removeWhere((i) => ids is List && ids.contains(i['id']));
        return {'left': inbox.length};
      case 'sendGift':
        if (!friends.contains(uid)) return _no('not-friends');
        if (!gifted.add('$uid')) return _no('sent');
        points['$uid'] = (points[uid] ?? 0) + 1;
        return {'ok': true, 'kindness': ++kindness, 'level': 1};
      case 'buyKind':
        final item = '${data['item']}';
        final price = Social.kindCaps[item]?.$2;
        if (price == null) return _no('unknown');
        if (!owned.contains(item)) {
          if (kindness < price) return _no('poor');
          kindness -= price;
          owned.add(item);
        }
        return {
          'ok': true,
          'kindness': kindness,
          'owned': [...owned],
        };
      case 'putTown':
        myTown = '${data['town']}';
        return {'ok': true};
      case 'visit':
        final who = _who(uid);
        if (who == null || !friends.contains(uid)) return _no('closed');
        return {
          'ok': true,
          'card': _json(who),
          // A Dreamfolk's town is yours in a mirror.
          'town': towns[uid] ?? myTown,
          'sparkles': 12 + (sparkled.contains(uid) ? 1 : 0),
          'sparkled': sparkled.contains(uid),
          'watered': watered.contains(uid),
          'friends': true,
        };
      case 'sparkle':
        sparkled.add('$uid');
        return {'ok': true, 'sparkles': 13};
      case 'water':
        if (!watered.add('$uid')) return _no('done');
        points['$uid'] = (points[uid] ?? 0) + 1;
        inbox.add({'id': 'watered-$uid', 'kind': 'thanks', 'minutes': 2});
        return {'ok': true, 'level': 1};
      case 'score':
        final now = data['totals']! as Map;
        final before = _deeds;
        if (before != null) {
          for (final k in now.keys) {
            leaguePoints +=
                ((now[k] as int) - (before[k] as int)) * (_pays[k] ?? 0);
          }
        }
        _deeds = now;
        return _league();
      case 'clan':
        return clan ?? const <String, Object?>{};
      case 'clans':
        final words = '${data['words'] ?? ''}'.trim().toLowerCase();
        return [
          for (final c in clans)
            if ('${c['name']}'.toLowerCase().contains(words)) c,
        ];
      case 'joinClan' || 'quickJoin':
        final line = action == 'quickJoin'
            ? clans.first
            : clans.where((c) => c['id'] == data['id']).firstOrNull;
        if (line == null) return _no('gone');
        if (line['kind'] == 'ask') return {'ok': true, 'joined': false};
        clan = _clanOf(line, 'member');
        return {'ok': true, 'joined': true};
      case 'makeClan':
        final wanted = '${data['name']}'.trim();
        if (wanted.length < Social.nameMin) return _no('too-short');
        if (clans.any((c) => c['name'] == wanted)) return _no('taken');
        clan = _clanOf({
          ...data,
          'id': 'my_clan',
          'name': wanted,
          'official': false,
          'level': 1,
        }, 'leader');
        return {'ok': true, 'id': 'my_clan'};
      case 'editClan':
        clan = {...clan!, ...data, 'name': clan!['name']};
        return {'ok': true};
      case 'leaveClan':
        clan = null;
        return {'ok': true};
      case 'clanAnswer' || 'clanRemove' || 'clanRole':
        final members = clan!['members']! as List<Map<String, Object?>>;
        final asking = clan!['asking']! as List;
        if (action == 'clanAnswer') {
          final who = asking.firstWhere((a) => (a as Map)['uid'] == uid) as Map;
          clan!['asking'] = [
            for (final a in asking)
              if (a != who) a,
          ];
          if (data['yes'] == true) {
            members.add({...who.cast(), 'role': 'member', 'points': 0});
          }
        } else if (action == 'clanRemove') {
          members.removeWhere((m) => m['uid'] == uid);
        } else {
          members.firstWhere((m) => m['uid'] == uid)['role'] = data['role'];
        }
        return {'ok': true};
      case 'openChest':
        final chest = clan!['chest']! as Map<String, Object?>;
        final had = chest['taken']! as List<Object?>;
        final fresh = [
          for (var t = 1; t <= (chest['tiers']! as int); t++)
            if (!had.contains(t)) t,
        ];
        if (fresh.isEmpty) return _no('nothing');
        chest['taken'] = [...had, ...fresh];
        final stars = fresh.fold(0, (a, t) => a + Social.chestStars[t - 1]);
        inbox.add({
          'id': 'chest-${fresh.join()}',
          'kind': 'chest',
          'stars': stars,
        });
        return {'ok': true, 'stars': stars};
      case 'askHelp':
        (clan!['help']! as List).add({
          'id': 'help-me',
          'uid': 'me',
          'name': name,
          'item': data['item'],
          'need': 5,
          'got': 0,
          'gave': 0,
        });
        return {'ok': true};
      case 'giveHelp':
        final h = (clan!['help']! as List).firstWhere(
          (h) => (h as Map)['id'] == data['id'],
        ) as Map<String, Object?>;
        h['got'] = (h['got']! as int) + 1;
        h['gave'] = (h['gave']! as int) + 1;
        return {'ok': true, 'item': h['item'], 'kindness': ++kindness};
      case 'chat':
        final room = '${data['room']}';
        if (room == 'clan' && clan == null) return {'reason': 'closed'};
        if (room == 'global' && young) return {'reason': 'closed'};
        if (room == 'global' && !rules) return {'reason': 'rules'};
        return {
          'msgs': [
            for (final m in rooms[room]!)
              if (!blocked.contains(m['uid'])) m,
          ],
          'rules': rules,
          'young': young,
          'mutedUntil': mutedUntil,
          'warned': mutedUntil > 0,
          'gap': 3000,
        };
      case 'chatRules':
        rules = true;
        young = data['young'] == true;
        return {'ok': true};
      case 'say':
        final text = data['text'];
        if (text != null && !rules) return _no('rules');
        final room = rooms['${data['room']}']!;
        if (text is String) {
          if (_contact.hasMatch(text)) return _no('contact');
          final said = room.where((m) => m['me'] == true && m['text'] != null);
          if (said.lastOrNull?['text'] == text) return _no('same');
        }
        room.add({
          'id': 'mine-${room.length}',
          'uid': 'me',
          'name': name,
          'me': true,
          for (final k in const ['text', 'phrase', 'sticker'])
            if (data[k] != null) k: data[k],
        });
        return {'ok': true};
      case 'report':
        reports.add(data);
        for (final r in rooms.values) {
          r.removeWhere((m) => m['id'] == data['id']);
        }
        return {'ok': true};
      case 'pushTo':
        pushTo = data['fid'] as String?;
        return {'ok': true, 'on': pushTo != null};
      case 'deleteMe':
        deleted = true;
        clan = null;
        friends.clear();
        return {'ok': true};
      case 'visitors':
        return {'sparkles': 4, 'visitors': visitors};
    }
    throw const OfflineException();
  }

  Map<String, Object?> _ask(String id) {
    if (blocked.contains(id)) return _no('blocked');
    if (friends.contains(id)) return _no('already-friends');
    if (asked.contains(id)) return _no('already-sent');
    if (asking.remove(id)) {
      friends.add(id);
      return {'ok': true, 'friends': true};
    }
    asked.add(id);
    return {'ok': true, 'friends': false};
  }
}
