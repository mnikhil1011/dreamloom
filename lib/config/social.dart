/// Friends, clans and everything between players (1.7).
///
/// Off unless the build asks for it (--dart-define=SOCIAL=true), so the
/// closed test's 1.6 builds don't change while 1.7 is made.
abstract final class Social {
  static bool on = const bool.fromEnvironment('SOCIAL');

  /// How often the game tells the server it is being played. The server
  /// counts gaps of up to seven minutes.
  static const Duration ping = Duration(minutes: 5);

  static const int nameStars = 50;
  static const int nameMin = 3;
  static const int nameMax = 20;
  static const int maxFriends = 100;

  /// Nightcap colours to choose from, by the name the server knows.
  static const Map<String, int> avatars = {
    'cap_rose': 0xFFFF9FC8,
    'cap_sky': 0xFF6FB8FF,
    'cap_mint': 0xFF7FE0B8,
    'cap_plum': 0xFF9B7BFF,
    'cap_sun': 0xFFF6C75A,
    'cap_coral': 0xFFFF9A76,
    'cap_teal': 0xFF4FC7D1,
    'cap_cloud': 0xFFDCE3FF,
  };

  static const List<InviteStep> steps = [
    InviteStep(
      1,
      'Played on 3 days',
      friendStars: 50,
      stars: 50,
      picture: 'menu_missions',
    ),
    InviteStep(
      2,
      'First Dawn',
      friendBoostHours: 12,
      stars: 50,
      picture: 'menu_boost',
    ),
    InviteStep(
      3,
      'Played on 7 of the first 14 days',
      friendStars: 100,
      stars: 100,
      picture: 'menu_trophy',
    ),
    InviteStep(
      4,
      'The Sleepsea, and 14 days in the first 30',
      lantern: true,
      picture: 'dream_boat',
    ),
  ];
}

/// One step of an invited friend, and what both sides get.
class InviteStep {
  const InviteStep(
    this.n,
    this.label, {
    required this.picture,
    this.friendStars = 0,
    this.friendBoostHours = 0,
    this.stars = 0,
    this.lantern = false,
  });

  final int n;
  final String label;
  final String picture;
  final int friendStars;
  final int friendBoostHours;
  final int stars;

  /// Both get the Kindred Lantern.
  final bool lantern;
}
