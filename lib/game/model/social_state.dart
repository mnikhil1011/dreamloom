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

  SocialState copyWith({
    Set<String>? taken,
    int? rung,
    int? lanterns,
    bool? linkSent,
    String? avatar,
    bool? bestFriend,
    int? clanLevel,
  }) => SocialState(
    taken: taken ?? this.taken,
    rung: rung ?? this.rung,
    lanterns: lanterns ?? this.lanterns,
    linkSent: linkSent ?? this.linkSent,
    avatar: avatar ?? this.avatar,
    bestFriend: bestFriend ?? this.bestFriend,
    clanLevel: clanLevel ?? this.clanLevel,
  );

  Map<String, Object?> toJson() => {
    'taken': taken.toList(),
    'rung': rung,
    'lanterns': lanterns,
    'linkSent': linkSent,
    'avatar': avatar,
    'bestFriend': bestFriend,
    'clanLevel': clanLevel,
  };

  factory SocialState.fromJson(Map<String, Object?> json) {
    final taken = json['taken'];
    return SocialState(
      taken: Set.unmodifiable({
        if (taken is List)
          for (final v in taken)
            if (v is String) v,
      }),
      rung: readCount(json['rung']),
      lanterns: readCount(json['lanterns']),
      linkSent: readBool(json['linkSent']),
      avatar: switch (json['avatar']) {
        final String v => v,
        _ => '',
      },
      bestFriend: readBool(json['bestFriend']),
      clanLevel: readIntIn(json['clanLevel'], 0, 5),
    );
  }
}
