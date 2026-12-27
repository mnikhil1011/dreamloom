import 'dart:convert';
import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/islands.dart';
import '../model/game_state.dart';
import 'engine.dart';

/// One thing waiting on the server: a step of an invite, a rung of the
/// ladder, later a gift.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    this.from = '',
    this.stars = 0,
    this.boostHours = 0,
    this.lantern = false,
    this.ladder = 0,
    this.minutes = 0,
    this.avatar = '',
    this.sticker = '',
    this.item = '',
    this.place = 0,
    this.zone = '',
  });

  final String id;

  /// 'welcome' (a new player's step), 'invite' (their inviter's),
  /// 'ladder', 'gift', 'water' (a friend watered the tree), 'thanks' (for
  /// watering theirs), 'league' (a week is over), 'chest' (the clan's),
  /// 'help' (a clanmate gave a material).
  final String kind;
  final String from;
  final int stars;
  final double boostHours;
  final bool lantern;
  final int ladder;

  /// Dream dust: minutes of the town's income.
  final double minutes;
  final String avatar;
  final String sticker;

  /// One island material from a clanmate (see [SocialRules.has]).
  final String item;

  /// How a week in the league ended.
  final int place;
  final String zone;

  /// Waits until the player opens it; the rest is paid as it comes.
  bool get isGift => kind == 'gift';

  /// Null for something this version doesn't know: it stays on the server
  /// until an update can pay it.
  static InboxItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final kind = raw['kind'];
    if (id is! String || id.isEmpty || !kinds.contains(kind)) return null;
    // A real reward is far below these; a wrong number can't flood a save.
    double n(String key, double max) => switch (raw[key]) {
      final num v when v.isFinite => v.toDouble().clamp(0, max),
      _ => 0,
    };
    String text(String key) => switch (raw[key]) {
      final String v => v,
      _ => '',
    };
    return InboxItem(
      id: id,
      kind: kind as String,
      from: text('from'),
      stars: n('stars', 1000).toInt(),
      boostHours: n('boostHours', 24),
      lantern: raw['lantern'] == true,
      ladder: n('ladder', 100).toInt(),
      minutes: n('minutes', 30),
      avatar: text('avatar'),
      sticker: text('sticker'),
      item: text('item'),
      place: n('place', 20).toInt(),
      zone: text('zone'),
    );
  }

  static const Set<String> kinds = {
    'welcome',
    'invite',
    'ladder',
    'gift',
    'water',
    'thanks',
    'league',
    'chest',
    'help',
  };
}

/// The part of the social side that touches the save.
abstract final class SocialRules {
  /// Pays every item not paid yet and remembers its id.
  static GameState receive(
    GameState s,
    Iterable<InboxItem> items,
    DateTime now,
  ) {
    var next = s;
    for (final i in items) {
      if (next.social.taken.contains(i.id)) continue;
      var stars = i.stars;
      var hours = i.boostHours;
      var rung = next.social.rung;
      for (final t in Balance.inviteLadder) {
        // A rung missed (its item lost) is paid with the next one; one
        // already had from the 1.6 invites is not paid again.
        if (t.friends > i.ladder || t.friends <= next.friendsWhoCount) continue;
        stars += t.stars;
        hours += t.boostHours;
        rung = math.max(rung, t.friends);
      }
      next = Engine.addEarnings(next, dust(next, i, now));
      if (i.item.isNotEmpty) next = addMaterial(next, i.item, 1);
      next = next.copyWith(
        stars: next.stars + stars,
        // A gift: it may go past the usual limit on boosts.
        boostEndMs: hours > 0
            ? math.max(next.boostEndMs, now.millisecondsSinceEpoch) +
                  (hours * Duration.millisecondsPerHour).round()
            : null,
        social: next.social.copyWith(
          taken: Set.unmodifiable({...next.social.taken, i.id}),
          rung: rung,
          lanterns: next.social.lanterns + (i.lantern ? 1 : 0),
        ),
      );
    }
    return next;
  }

  /// What clanmates can ask each other for, island by island.
  static const List<String> materials = ['pearl', 'fruit', 'sand'];

  /// How many of a material are in hand; null before its island opened.
  static int? has(GameState s, String item) => switch (item) {
    'pearl' when s.islands.visited.contains(IslandId.sleepsea) =>
      s.islands.sea.pearls.first,
    'fruit' when s.islands.visited.contains(IslandId.stargarden) =>
      s.islands.garden.fruit,
    'sand' when s.islands.visited.contains(IslandId.dunes) =>
      s.islands.dunes.sleep,
    _ => null,
  };

  /// Adds [n] (or takes, never below zero).
  static GameState addMaterial(GameState s, String item, int n) {
    final i = s.islands;
    final next = switch (item) {
      'pearl' => i.copyWith(
        sea: i.sea.copyWith(
          pearls: [
            math.max(0, i.sea.pearls.first + n),
            ...i.sea.pearls.skip(1),
          ],
        ),
      ),
      'fruit' => i.copyWith(
        garden: i.garden.copyWith(fruit: math.max(0, i.garden.fruit + n)),
      ),
      'sand' => i.copyWith(
        dunes: i.dunes.copyWith(sleep: math.max(0, i.dunes.sleep + n)),
      ),
      _ => i,
    };
    return s.copyWith(islands: next);
  }

  /// Everything done by hand so far that scores in the league (POINTS in
  /// functions/src/league.ts).
  static Map<String, int> deeds(GameState s) => {
    'missions': s.stats.missionsDone,
    'orders': s.stats.commissionsDone,
    'dives': s.islands.sea.dives,
    'trips': s.islands.sea.tripsDone,
    'harvests': s.islands.garden.harvests,
    'caravans': s.islands.dunes.handTrips,
  };

  static GameState rules(GameState s, {required bool young}) => s.copyWith(
    social: s.social.copyWith(rules: true, young: s.social.young || young),
  );

  /// The account is gone from the server. What was earned stays.
  static GameState left(GameState s) => s.copyWith(
    social: s.social.copyWith(
      left: true,
      rules: false,
      taken: const {},
      clanLevel: 0,
      helpSeen: const {},
      leagueEnds: 0,
    ),
    invite: s.invite.copyWith(clearMyCode: true),
  );

  static GameState startAnew(GameState s) =>
      s.copyWith(social: s.social.copyWith(left: false));

  /// 16 or older on [now]; the birth month itself counts as not yet.
  static bool isYoung(int year, int month, DateTime now) =>
      (now.year - year) * 12 + now.month - month <= 16 * 12;

  static GameState clanLevel(GameState s, int level) =>
      s.social.clanLevel == level
      ? s
      : s.copyWith(social: s.social.copyWith(clanLevel: level));

  /// What [i]'s dream dust is worth now.
  static double dust(GameState s, InboxItem i, DateTime now) =>
      Engine.rewardIncome(s, now) * i.minutes * 60;

  /// A picture of the town for visitors: its buildings and looks, nothing
  /// about the player. Reads back with [townFrom].
  static String townPicture(GameState s) {
    final j = s.toJson();
    final islands = j['islands']! as Map<String, Object?>;
    final launch = j['launch']! as Map<String, Object?>;
    return jsonEncode({
      for (final k in const [
        'schemaVersion',
        'tutorialStep',
        'dawnCount',
        'growth',
        'town',
        'looms',
        'stations',
        'unlocked',
        'research',
      ])
        k: j[k],
      'islands': {
        'boatRepaired': islands['boatRepaired'],
        'bottleRead': true,
        'visited': islands['visited'],
      },
      'launch': {'packs': launch['packs'], 'keepsake': launch['keepsake']},
      'social': {
        'lanterns': s.social.lanterns,
        'bestFriend': s.social.bestFriend,
      },
    });
  }

  /// Null when it can't be read (a newer game sent it).
  static GameState? townFrom(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text);
      if (j is! Map<String, Object?>) return null;
      if (j['schemaVersion'] != currentSchemaVersion) return null;
      return GameState.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  static GameState bestFriend(GameState s) => s.social.bestFriend
      ? s
      : s.copyWith(social: s.social.copyWith(bestFriend: true));

  /// The server struck these off: their ids need no keeping.
  static GameState settled(GameState s, Set<String> ids) => s.copyWith(
    social: s.social.copyWith(
      taken: Set.unmodifiable(s.social.taken.difference(ids)),
    ),
  );

  /// The server took this player's invite ([code]), or never will (null).
  /// The 1.6 gift for a first Dawn is replaced by the steps.
  static GameState linked(GameState s, String? code) => s.copyWith(
    social: s.social.copyWith(linkSent: true),
    invite: code == null
        ? s.invite.copyWith(clearAppliedCode: true)
        : s.invite.copyWith(
            appliedCode: code,
            codeConfirmed: true,
            inviteeGiftClaimed: true,
          ),
  );

  static GameState myCode(GameState s, String code) =>
      s.copyWith(invite: s.invite.copyWith(myCode: code));

  static GameState pickAvatar(GameState s, String id) =>
      s.copyWith(social: s.social.copyWith(avatar: id));

  /// Pays for a new name (the first is free).
  static GameState payName(GameState s, int stars) =>
      s.stars < stars ? s : s.copyWith(stars: s.stars - stars);
}

extension SocialGame on GameState {
  /// Friends whose rewards count for the ladder's perks: those of the 1.6
  /// invites, or the rungs of the 1.7 ones.
  int get friendsWhoCount => math.max(invite.friendsRewarded, social.rung);
}
