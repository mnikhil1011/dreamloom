/// Every day of the week has something on (2.0), in the player's own time:
/// the Dream Rush on Monday and Tuesday, the Lantern Wheel on Wednesday,
/// the main event from Thursday to Sunday (events.dart). Moon nights and
/// festivals come on top.
library;

import 'content.dart';

enum DayPlan { rush, wheel, main }

/// What finishing goals of a main event is worth on the shelf.
enum EventBadge {
  bronze('Bronze'),
  silver('Silver'),
  gold('Gold'),
  dream('Dream');

  const EventBadge(this.label);
  final String label;
}

/// One field of the Lantern Wheel. [minutes] is dreamlight.
class WheelField {
  const WheelField(
    this.weight, {
    this.reward = const Reward(),
    this.minutes = 0,
  });

  final int weight;
  final Reward reward;
  final int minutes;
}

abstract final class Week {
  static DayPlan planOf(DateTime time) => switch (time.toLocal().weekday) {
    DateTime.monday || DateTime.tuesday => DayPlan.rush,
    DateTime.wednesday => DayPlan.wheel,
    _ => DayPlan.main,
  };

  // --------------------------------------------------------- Dream Rush

  static const String rushName = 'Dream Rush';

  /// How many tasks, and what the first, second... finished one pays, in
  /// whichever order they are done. Paid at once, so none is ever lost.
  static const List<Reward> rush = [
    Reward(shards: 3),
    Reward(cards: 1),
    Reward(shards: 5),
    Reward(cards: 2),
    Reward(shards: 8),
    Reward(stars: 3, cards: 1, cardRarity: Rarity.rare),
  ];

  /// All of the home town, all things done there anyway. The six of a week
  /// are drawn from those that can be done.
  static const List<MissionTemplate> tasks = [
    MissionTemplate(
      'rush_levels',
      MissionMetric.levelsBought,
      20,
      Reward(),
      text: 'Buy {0} levels',
    ),
    MissionTemplate(
      'rush_upgrades',
      MissionMetric.upgradesBought,
      6,
      Reward(),
      text: 'Upgrade buildings {0} times',
    ),
    MissionTemplate(
      'rush_missions',
      MissionMetric.missionsDone,
      2,
      Reward(),
      text: 'Finish {0} missions',
    ),
    MissionTemplate(
      'rush_requests',
      MissionMetric.commissionsDone,
      2,
      Reward(),
      text: 'Finish {0} dream requests',
    ),
    MissionTemplate(
      'rush_build',
      MissionMetric.buildsDone,
      1,
      Reward(),
      text: 'Finish something the builders make',
    ),
    MissionTemplate(
      'rush_taps',
      MissionMetric.taps,
      30,
      Reward(),
      text: 'Tap buildings {0} times',
    ),
    MissionTemplate(
      'rush_chest',
      MissionMetric.chestsClaimed,
      1,
      Reward(),
      text: 'Open the daily chest',
    ),
    // These three can always be done.
    MissionTemplate(
      'rush_earn_1',
      MissionMetric.earned,
      10,
      Reward(),
      text: 'Earn {0} dreamlight',
    ),
    MissionTemplate(
      'rush_earn_2',
      MissionMetric.earned,
      30,
      Reward(),
      text: 'Earn {0} dreamlight',
    ),
    MissionTemplate(
      'rush_earn_3',
      MissionMetric.earned,
      90,
      Reward(),
      text: 'Earn {0} dreamlight',
    ),
  ];

  static final Map<String, MissionTemplate> taskById = {
    for (final t in tasks) t.id: t,
  };

  // ------------------------------------------------------ Lantern Wheel

  static const String wheelName = 'Lantern Wheel';

  /// Each task of the rush and each goal of the main event gives a ticket.
  /// They keep until they are used; the first spin of the day needs none.
  static const int mostTickets = 99;

  /// The last field is the big one; it comes at the latest on this spin.
  static const int sureAt = 10;
  static const List<WheelField> wheel = [
    WheelField(22, reward: Reward(shards: 3)),
    WheelField(20, minutes: 10),
    WheelField(17, reward: Reward(cards: 1)),
    WheelField(14, reward: Reward(shards: 6)),
    WheelField(11, minutes: 30),
    WheelField(8, reward: Reward(stars: 1)),
    WheelField(5, reward: Reward(cards: 1, cardRarity: Rarity.rare)),
    WheelField(3, reward: Reward(stars: 5, cards: 1, cardRarity: Rarity.epic)),
  ];

  // --------------------------------------------------------- main event

  /// Goals reached for bronze, silver, gold and dream. Gold is the last
  /// one a relaxed player reaches; the three after it are for the keen.
  static const List<int> badgeAt = [3, 5, 7, 10];

  /// Playing the town brings some of the event's currency: so many seconds
  /// of what its helpers make for every deed.
  static const double dropSeconds = 20;

  /// What the currency left at the end turns into: minutes of dreamlight
  /// for each goal reached.
  static const int leftMinutes = 3;

  /// Night Pass points for a goal of the main event and a task of the rush.
  static const int passGoal = 3;
  static const int passTask = 2;
}
