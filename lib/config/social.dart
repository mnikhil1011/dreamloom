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

  /// Nightcaps bought with Kindness, and their price (KIND_SHOP in
  /// functions/src/kindness.ts).
  static const Map<String, (int color, int price)> kindCaps = {
    'cap_kind_gold': (0xFFFFE07A, 20),
    'cap_kind_night': (0xFF5A4FD0, 30),
    'cap_kind_blossom': (0xFFFF7FB0, 40),
    'cap_kind_ember': (0xFFFF6B4A, 60),
    'cap_kind_frost': (0xFFBFF3FF, 80),
    'cap_kind_aurora': (0xFF5DF2B4, 120),
  };

  /// Points of friendship each level needs (LEVELS there).
  static const List<int> friendLevels = [0, 6, 18, 36, 60];
  static int friendLevel(int points) =>
      friendLevels.where((p) => points >= p).length;

  /// The stickers a gift can carry (STICKERS there).
  static const List<String> stickers = [
    'hug',
    'moon',
    'star',
    'heart',
    'sleep',
    'cake',
  ];

  /// A new picture of the town goes to the server at most this often.
  static const Duration townEvery = Duration(minutes: 10);

  // --------------------------------------------------------- the league

  /// The leagues from the first to the last, with their colours.
  static const List<(String, int)> tiers = [
    ('Pillow League', 0xFFDCE3FF),
    ('Lantern League', 0xFFFFB45E),
    ('Moon League', 0xFFFFE7A3),
    ('Star League', 0xFF7FC4FF),
    ('Aurora League', 0xFF5DF2B4),
    ('Dawn League', 0xFFFF9FC8),
  ];

  // ------------------------------------------------------------- clans

  /// Clan level -> more earned while away.
  static double clanAway(int level) => 0.02 * level.clamp(0, 5);
  static const int clanMembers = 30;
  static const int aboutMax = 80;

  /// Stars in each tier of the clan chest, and for the three who brought
  /// most (CHEST_STARS and TOP_STARS in functions/src/clans.ts).
  static const List<int> chestStars = [10, 20, 40];

  /// The colours an emblem is made of.
  static const List<int> emblemColors = [
    0xFFF4F1FF,
    0xFF6FB8FF,
    0xFF7FE0B8,
    0xFF7A5CFF,
    0xFFF6C75A,
    0xFFFF7E67,
    0xFF1F6F8B,
    0xFFFF9FC8,
  ];

  // -------------------------------------------------------------- chat

  static const int textMax = 120;

  /// While a room is open it is read again this often.
  static const Duration chatEvery = Duration(seconds: 7);

  /// Ready phrases (PHRASES in functions/src/chat.ts) and their words.
  static const Map<String, String> phrases = {
    'hello': 'Hello, dreamers!',
    'thanks': 'Thank you!',
    'luck': 'Good luck this week!',
    'night': 'Good night!',
    'welcome': 'Welcome!',
    'congrats': 'Well done!',
    'chest': 'Let’s fill the chest!',
    'gifts': 'I sent gifts!',
    'pearls': 'I need pearls',
    'fruit': 'I need starfruit',
    'sand': 'I need sleep sand',
    'yes': 'Yes!',
    'no': 'Not now',
    'sorry': 'Sorry!',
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
      'Settle in the town',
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
