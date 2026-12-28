/// The bedtime dream (1.9): in the evening the town is tucked in with one of
/// three dreams, in the morning that dream is opened: a Dream Postcard with
/// what was found in it, and a day on which the town earns a little more
/// and one kind of building goes up faster. Free, and nothing runs out: a
/// dream waits until somebody comes to open it.
library;

import 'roster.dart';

abstract final class Bedtime {
  /// From this Town Level: the first evening has enough that is new.
  static const int level = 5;

  /// How many dreams to choose from.
  static const int choices = 3;

  /// Everything the town earns, on the day of a dream.
  static const double income = 1.1;

  /// How much faster buildings of the dream's kind go up that day.
  static const double speed = 1.5;

  /// What was found in it: minutes of the town's income, and moon shards.
  static const int minutes = 20;
  static const int shards = 2;

  /// Postcards kept in the album; the oldest goes first.
  static const int album = 30;

  /// The button in the town shows from this hour on, and until [night].
  static const int evening = 18;
  static const int night = 4;

  static bool isEvening(DateTime now) {
    final h = now.toLocal().hour;
    return h >= evening || h < night;
  }

  /// The dream of a kind of building: its name, and what the town did in it.
  static const Map<BuildGroup, (String, String)> dreams = {
    BuildGroup.homes: ('A cozy dream', 'Every pillow had a little door.'),
    BuildGroup.gather: ('A moonlit dream', 'It rained moonlight, upwards.'),
    BuildGroup.weave: ('A woven dream', 'The looms were humming in tune.'),
    BuildGroup.deliver: ('A flying dream', 'All the letters had wings.'),
    BuildGroup.fun: ('A funny dream', 'A nightmare told the best jokes.'),
    BuildGroup.helpers: ('A friendly dream', 'Everybody helped a snail home.'),
  };
}
