import 'invite_service.dart' show OfflineException;

export 'invite_service.dart' show OfflineException;

/// The door to the social server (functions/src/api.ts): an action by its
/// name, its answer as plain data. Throws [OfflineException] when no
/// answer came, whatever the cause; nothing is lost, the caller asks again.
abstract interface class SocialService {
  Future<Object?> call(String action, [Map<String, Object?> data]);

  /// Lets go of the sign-in after the account was deleted.
  Future<void> forget();
}

/// Used while there is no server to talk to.
class OfflineSocial implements SocialService {
  const OfflineSocial();

  @override
  Future<Object?> call(
    String action, [
    Map<String, Object?> data = const {},
  ]) async => throw const OfflineException();

  @override
  Future<void> forget() async {}
}

String _text(Object? v) => v is String ? v : '';
int _count(Object? v) => v is num && v.isFinite && v > 0 ? v.toInt() : 0;

/// What everyone may see of a player.
class PlayerCard {
  const PlayerCard({
    required this.uid,
    required this.name,
    this.avatar = '',
    this.town = 0,
    this.dawns = 0,
    this.islands = 0,
    this.showcase = const [],
    this.badge = 0,
    this.away = 0,
    this.frame = 0,
    this.code,
    this.points = 0,
    this.canGift = false,
    this.canWater = false,
  });

  final String uid;
  final String name;
  final String avatar;
  final int town;
  final int dawns;
  final int islands;
  final List<String> showcase;

  /// Friends they brought who stayed.
  final int badge;

  /// Days since they last played (30 = a month or more).
  final int away;

  /// Last week's place in the league, 1 to 3, for a week.
  final int frame;

  /// Only on your own card.
  final String? code;

  /// Only on friends: how close you are, and what can be given today.
  final int points;
  final bool canGift;
  final bool canWater;

  static PlayerCard? fromJson(Object? raw) {
    if (raw is! Map || _text(raw['uid']).isEmpty) return null;
    final showcase = raw['showcase'];
    return PlayerCard(
      uid: _text(raw['uid']),
      name: _text(raw['name']),
      avatar: _text(raw['avatar']),
      town: _count(raw['town']),
      dawns: _count(raw['dawns']),
      islands: _count(raw['islands']),
      showcase: [
        if (showcase is List)
          for (final v in showcase)
            if (v is String) v,
      ],
      badge: _count(raw['badge']),
      away: _count(raw['away']),
      frame: _count(raw['frame']),
      code: raw['code'] is String ? raw['code'] as String : null,
      points: _count(raw['points']),
      canGift: raw['gift'] == true,
      canWater: raw['water'] == true,
    );
  }

  static List<PlayerCard> list(Object? raw) => [
    if (raw is List)
      for (final v in raw) ?fromJson(v),
  ];
}

/// Somebody who came by your town.
class Visitor {
  const Visitor({
    required this.uid,
    required this.name,
    required this.avatar,
    required this.watered,
  });

  final String uid;
  final String name;
  final String avatar;

  /// They watered the tree; else they left a sparkle.
  final bool watered;

  static List<Visitor> list(Object? raw) => [
    if (raw is List)
      for (final v in raw)
        if (v is Map && _text(v['uid']).isNotEmpty)
          Visitor(
            uid: _text(v['uid']),
            name: _text(v['name']),
            avatar: _text(v['avatar']),
            watered: v['did'] == 'water',
          ),
  ];
}

/// A friend's town as it stands at the door.
class TownVisit {
  const TownVisit({
    required this.card,
    required this.town,
    required this.sparkles,
    required this.sparkled,
    required this.watered,
  });

  final PlayerCard card;

  /// Null when they have not sent a picture yet.
  final String? town;
  final int sparkles;
  final bool sparkled;
  final bool watered;

  static TownVisit? fromJson(Object? raw) {
    if (raw is! Map || raw['ok'] != true) return null;
    final card = PlayerCard.fromJson(raw['card']);
    if (card == null) return null;
    return TownVisit(
      card: card,
      town: raw['town'] is String ? raw['town'] as String : null,
      sparkles: _count(raw['sparkles']),
      sparkled: raw['sparkled'] == true,
      watered: raw['watered'] == true,
    );
  }
}

/// A friend who came through the player's link.
class InvitedFriend {
  const InvitedFriend({
    required this.name,
    this.steps = const {},
    this.played = 0,
  });

  final String name;
  final Set<int> steps;
  final int played;

  static List<InvitedFriend> list(Object? raw) => [
    if (raw is List)
      for (final v in raw)
        if (v is Map)
          InvitedFriend(
            name: _text(v['name']),
            played: _count(v['played']),
            steps: {
              if (v['steps'] case final List<Object?> l)
                for (final n in l)
                  if (n is num) n.toInt(),
            },
          ),
  ];
}
