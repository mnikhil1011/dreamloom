import 'social_service.dart';

String _text(Object? v) => v is String ? v : '';
int _count(Object? v) => v is num && v.isFinite && v > 0 ? v.toInt() : 0;
List<Object?> _list(Object? v) => v is List ? v : const [];

enum LeagueZone { up, stay, down }

/// One of the twenty in a week's league.
class LeagueRow {
  const LeagueRow({
    required this.name,
    required this.avatar,
    required this.points,
    this.me = false,
    this.folk = false,
    this.zone = LeagueZone.stay,
    this.card,
  });

  final String name;
  final String avatar;
  final int points;
  final bool me;

  /// Played by the game: the row says so.
  final bool folk;
  final LeagueZone zone;

  /// Of a person.
  final PlayerCard? card;
}

/// The week's Dream League as the server last told it.
class LeagueInfo {
  const LeagueInfo({
    required this.tier,
    required this.endsAt,
    required this.rows,
    required this.points,
    required this.today,
    required this.dayCap,
    required this.toMoveUp,
  });

  final int tier;
  final DateTime endsAt;

  /// Empty until this week's first point.
  final List<LeagueRow> rows;
  final int points;
  final int today;
  final int dayCap;
  final int toMoveUp;

  int get place => rows.indexWhere((r) => r.me) + 1;
  LeagueZone get zone =>
      rows.where((r) => r.me).firstOrNull?.zone ?? LeagueZone.stay;

  /// Points still missing to move up as things stand; 0 when on the way.
  int get missing {
    if (zone == LeagueZone.up) return 0;
    final people = [
      for (final r in rows)
        if (!r.folk && !r.me) r.points,
    ];
    final fifth = people.length >= 5 ? people[4] + 1 : 0;
    final goal = fifth > toMoveUp ? fifth : toMoveUp;
    return goal > points ? goal - points : 0;
  }

  static LeagueInfo? fromJson(Object? raw) {
    if (raw is! Map || raw['tier'] is! num) return null;
    return LeagueInfo(
      tier: _count(raw['tier']),
      endsAt: DateTime.fromMillisecondsSinceEpoch(_count(raw['endsAt'])),
      rows: [
        for (final r in _list(raw['rows']))
          if (r is Map)
            LeagueRow(
              name: _text(r['name']),
              avatar: _text(r['avatar']),
              points: _count(r['points']),
              me: r['me'] == true,
              folk: r['folk'] == true,
              zone: switch (r['zone']) {
                'up' => LeagueZone.up,
                'down' => LeagueZone.down,
                _ => LeagueZone.stay,
              },
              card: PlayerCard.fromJson(r['card']),
            ),
      ],
      points: _count(raw['points']),
      today: _count(raw['today']),
      dayCap: _count(raw['dayCap']),
      toMoveUp: _count(raw['toMoveUp']),
    );
  }
}

/// A clan's sign: a shape and two colours, each 0 to 7.
class Emblem {
  const Emblem(this.shape, this.color, this.back);

  final int shape;
  final int color;
  final int back;

  static Emblem fromJson(Object? raw) => raw is Map
      ? Emblem(
          _count(raw['shape']) % 8,
          _count(raw['color']) % 8,
          _count(raw['back']) % 8,
        )
      : const Emblem(0, 0, 0);

  Map<String, Object?> toJson() => {
    'shape': shape,
    'color': color,
    'back': back,
  };
}

/// Who may come in: anyone, whoever is let in, nobody.
enum ClanKind {
  open,
  ask,
  closed;

  static ClanKind of(Object? v) =>
      values.where((k) => k.name == v).firstOrNull ?? open;
}

/// A clan in the list to choose from.
class ClanLine {
  const ClanLine({
    required this.id,
    required this.name,
    required this.about,
    required this.emblem,
    required this.kind,
    required this.minDawns,
    required this.official,
    required this.count,
    required this.level,
  });

  final String id;
  final String name;
  final String about;
  final Emblem emblem;
  final ClanKind kind;
  final int minDawns;

  /// One of Luma's lodges.
  final bool official;
  final int count;
  final int level;

  static List<ClanLine> list(Object? raw) => [
    for (final c in _list(raw))
      if (c is Map && _text(c['id']).isNotEmpty)
        ClanLine(
          id: _text(c['id']),
          name: _text(c['name']),
          about: _text(c['about']),
          emblem: Emblem.fromJson(c['emblem']),
          kind: ClanKind.of(c['kind']),
          minDawns: _count(c['minDawns']),
          official: c['official'] == true,
          count: _count(c['count']),
          level: _count(c['level']),
        ),
  ];
}

enum ClanRole { leader, co, member }

class ClanMember {
  const ClanMember(this.card, this.role, this.points);

  final PlayerCard card;
  final ClanRole role;

  /// Put in the chest this week.
  final int points;
}

class ClanChest {
  const ClanChest({
    required this.points,
    required this.goals,
    required this.tiers,
    required this.mine,
    required this.taken,
    required this.top,
  });

  final int points;
  final List<int> goals;

  /// Tiers reached.
  final int tiers;
  final int mine;
  final Set<int> taken;

  /// The three who brought most.
  final List<String> top;

  bool canOpen(String me, {bool last = false}) =>
      mine > 0 &&
      ([for (var t = 1; t <= tiers; t++) t].any((t) => !taken.contains(t)) ||
          (last && tiers > 0 && top.contains(me) && !taken.contains(0)));

  static ClanChest? fromJson(Object? raw) => raw is! Map
      ? null
      : ClanChest(
          points: _count(raw['points']),
          goals: [for (final g in _list(raw['goals'])) _count(g)],
          tiers: _count(raw['tiers']),
          mine: _count(raw['mine']),
          taken: {for (final t in _list(raw['taken'])) _count(t)},
          top: [for (final t in _list(raw['top'])) _text(t)],
        );
}

/// A clanmate asks for island materials.
class ClanHelp {
  const ClanHelp({
    required this.id,
    required this.uid,
    required this.name,
    required this.item,
    required this.need,
    required this.got,
    required this.gave,
  });

  final String id;
  final String uid;
  final String name;
  final String item;
  final int need;
  final int got;

  /// Given by me (two at most).
  final int gave;
}

/// The player's clan.
class ClanInfo {
  const ClanInfo({
    required this.id,
    required this.name,
    required this.about,
    required this.emblem,
    required this.kind,
    required this.minDawns,
    required this.official,
    required this.role,
    required this.level,
    required this.xp,
    required this.next,
    required this.members,
    required this.asking,
    required this.chest,
    required this.last,
    required this.help,
  });

  final String id;
  final String name;
  final String about;
  final Emblem emblem;
  final ClanKind kind;
  final int minDawns;
  final bool official;
  final ClanRole role;
  final int level;
  final int xp;

  /// Chest tiers the next level needs in all; null at the top.
  final int? next;
  final List<ClanMember> members;
  final List<PlayerCard> asking;
  final ClanChest chest;
  final ClanChest? last;
  final List<ClanHelp> help;

  static ClanRole _role(Object? v) =>
      ClanRole.values.where((r) => r.name == v).firstOrNull ?? ClanRole.member;

  static ClanInfo? fromJson(Object? raw) {
    if (raw is! Map || _text(raw['id']).isEmpty) return null;
    final chest = ClanChest.fromJson(raw['chest']);
    if (chest == null) return null;
    return ClanInfo(
      id: _text(raw['id']),
      name: _text(raw['name']),
      about: _text(raw['about']),
      emblem: Emblem.fromJson(raw['emblem']),
      kind: ClanKind.of(raw['kind']),
      minDawns: _count(raw['minDawns']),
      official: raw['official'] == true,
      role: _role(raw['role']),
      level: _count(raw['level']),
      xp: _count(raw['xp']),
      next: raw['next'] is num ? _count(raw['next']) : null,
      members: [
        for (final m in _list(raw['members']))
          if (PlayerCard.fromJson(m) case final card?)
            ClanMember(
              card,
              _role((m! as Map)['role']),
              _count((m as Map)['points']),
            ),
      ],
      asking: PlayerCard.list(raw['asking']),
      chest: chest,
      last: ClanChest.fromJson(raw['last']),
      help: [
        for (final h in _list(raw['help']))
          if (h is Map && _text(h['id']).isNotEmpty)
            ClanHelp(
              id: _text(h['id']),
              uid: _text(h['uid']),
              name: _text(h['name']),
              item: _text(h['item']),
              need: _count(h['need']),
              got: _count(h['got']),
              gave: _count(h['gave']),
            ),
      ],
    );
  }
}
