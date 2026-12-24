import 'content_state.dart';

/// What the save remembers of the social side; everything else lives on
/// the server.
class SocialState {
  const SocialState({
    this.taken = const {},
    this.rung = 0,
    this.lanterns = 0,
    this.linkSent = false,
    this.avatar = '',
    this.bestFriend = false,
    this.clanLevel = 0,
    this.leagueEnds = 0,
    this.rules = false,
    this.young = false,
    this.left = false,
    this.hideGlobal = false,
    this.hideClan = false,
    this.helpSeen = const {},
  });

  /// Inbox items already paid out here but not yet struck off by the
  /// server: a lost answer never pays twice.
  final Set<String> taken;

  /// The highest rung of the invite ladder paid (friends who stayed).
  final int rung;

  /// Kindred Lanterns: the first is the lantern, more make it brighter.
  final int lanterns;

  /// The invite this player came with was handed to the server.
  final bool linkSent;

  /// The nightcap on the profile card; '' = the first.
  final String avatar;

  /// A friendship reached level 5: the bench for two stands in town.
  final bool bestFriend;

  /// Level of the player's clan as last heard; 0 without one.
  final int clanLevel;

  /// End of the week's Dream League (ms) while they have points in it, for
  /// the reminder; 0 without any.
  final int leagueEnds;

  /// The community rules were read and accepted.
  final bool rules;

  /// Under 16 by their own answer: ready phrases only.
  final bool young;

  /// The account was deleted: nothing is sent until they start anew.
  final bool left;

  /// Rooms switched off in Settings.
  final bool hideGlobal;
  final bool hideClan;

  /// Clanmates' requests already looked at: no dot for them any more.
  final Set<String> helpSeen;

  SocialState copyWith({
    Set<String>? taken,
    int? rung,
    int? lanterns,
    bool? linkSent,
    String? avatar,
    bool? bestFriend,
    int? clanLevel,
    int? leagueEnds,
    bool? rules,
    bool? young,
    bool? left,
    bool? hideGlobal,
    bool? hideClan,
    Set<String>? helpSeen,
  }) => SocialState(
    taken: taken ?? this.taken,
    rung: rung ?? this.rung,
    lanterns: lanterns ?? this.lanterns,
    linkSent: linkSent ?? this.linkSent,
    avatar: avatar ?? this.avatar,
    bestFriend: bestFriend ?? this.bestFriend,
    clanLevel: clanLevel ?? this.clanLevel,
    leagueEnds: leagueEnds ?? this.leagueEnds,
    rules: rules ?? this.rules,
    young: young ?? this.young,
    left: left ?? this.left,
    hideGlobal: hideGlobal ?? this.hideGlobal,
    hideClan: hideClan ?? this.hideClan,
    helpSeen: helpSeen ?? this.helpSeen,
  );

  Map<String, Object?> toJson() => {
    'taken': taken.toList(),
    'rung': rung,
    'lanterns': lanterns,
    'linkSent': linkSent,
    'avatar': avatar,
    'bestFriend': bestFriend,
    'clanLevel': clanLevel,
    'leagueEnds': leagueEnds,
    'rules': rules,
    'young': young,
    'left': left,
    'hideGlobal': hideGlobal,
    'hideClan': hideClan,
    'helpSeen': helpSeen.toList(),
  };

  factory SocialState.fromJson(Map<String, Object?> json) {
    Set<String> texts(Object? list) => Set.unmodifiable({
      if (list is List)
        for (final v in list)
          if (v is String) v,
    });
    return SocialState(
      taken: texts(json['taken']),
      rung: readCount(json['rung']),
      lanterns: readCount(json['lanterns']),
      linkSent: readBool(json['linkSent']),
      avatar: switch (json['avatar']) {
        final String v => v,
        _ => '',
      },
      bestFriend: readBool(json['bestFriend']),
      clanLevel: readIntIn(json['clanLevel'], 0, 5),
      leagueEnds: readCount(json['leagueEnds']),
      rules: readBool(json['rules']),
      young: readBool(json['young']),
      left: readBool(json['left']),
      hideGlobal: readBool(json['hideGlobal']),
      hideClan: readBool(json['hideClan']),
      helpSeen: texts(json['helpSeen']),
    );
  }
}
