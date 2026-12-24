import '../config/social.dart';
import 'social_service.dart';

/// A small stand-in for the social server, with the same answers
/// (functions/src/social.ts), kept in memory. Tests use it, and test
/// builds without a server, where a few Dreamfolk play the friends: the
/// screens say so, nobody is passed off as a person.
class PracticeSocial implements SocialService {
  PracticeSocial({
    this.online = true,
    Map<String, PlayerCard>? people,
    Set<String>? friends,
    Set<String>? asking,
  }) : people = people ?? dreamfolk(),
       friends = friends ?? {'df_minna', 'df_oru'},
       asking = asking ?? {'df_tilly'};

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
      if (people[id] case final c?) _json(c),
  ];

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
              if (people[id] case final c?)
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
        return people.containsKey(uid) ? _ask('$uid') : _no('invalid');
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
        final who = people[uid];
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
