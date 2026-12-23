import '../../config/sleepsea.dart';
import '../model/game_state.dart';
import '../model/sea_state.dart';
import 'sleepsea.dart';

/// The Sleepsea's next step, one at a time: it shows a new player what to
/// do and always gives an old one something to aim for.
class SeaGoal {
  const SeaGoal(this.text, this.done, {this.glow = 0, this.stars = 0});
  final String text;
  final bool Function(SeaState s) done;

  /// Deepglow; 0 means five minutes of the reef.
  final double glow;
  final int stars;
}

abstract final class SeaGoals {
  static final List<SeaGoal> all = [
    SeaGoal('Make your first dive', (s) => s.dives >= 1, glow: 10),
    SeaGoal('Plant 5 pearls on the reef', (s) => s.plantedCount >= 5, glow: 15),
    SeaGoal(
      'Buy a bigger air tank',
      (s) => s.level(SeaUpgrade.air) >= 1,
      glow: 25,
    ),
    SeaGoal(
      'Make the hull stronger, to reach Twilight',
      (s) => s.level(SeaUpgrade.hull) >= 1,
      glow: 40,
    ),
    SeaGoal('Dive in Twilight', (s) => s.reached >= 1, glow: 60, stars: 5),
    SeaGoal(
      'Build a berth for your first diver',
      (s) => s.level(SeaUpgrade.berths) >= 1,
      glow: 80,
    ),
    SeaGoal(
      'Send your diver on a trip',
      (s) => s.tripsDone >= 1 || s.trips.any((t) => t != null),
      glow: 80,
    ),
    SeaGoal(
      'Send a pearl home for the looms',
      (s) => s.inlay > 0,
      glow: 100,
      stars: 5,
    ),
    SeaGoal('Reach Sleepsea rank 2', (s) => SeaRules.rank(s) >= 2, glow: 150),
    SeaGoal('Fill the reef with 30 pearls', (s) => s.plantedCount >= 30),
    SeaGoal(
      'Hire a reef tender',
      (s) => s.level(SeaUpgrade.tender) >= 1,
      stars: 5,
    ),
    SeaGoal(
      'Open the pearl workshop',
      (s) => s.level(SeaUpgrade.workshop) >= 1,
    ),
    SeaGoal('Reach Midnight', (s) => s.reached >= 2, stars: 10),
    SeaGoal('Greet the Dream Whale', (s) => s.whales >= 1, stars: 10),
    SeaGoal(
      'Read a whole bedtime story',
      (s) => s.pages.values.any((p) => p == 31),
      stars: 10,
    ),
    SeaGoal('Reach the Abyss', (s) => s.reached >= 3, stars: 15),
    SeaGoal(
      'Meet all three sea companions',
      (s) => s.companions.length >= Sleepsea.companions.length,
      stars: 15,
    ),
    SeaGoal('Reach the Trench', (s) => s.reached >= 4, stars: 20),
    SeaGoal('Reach the Sleeping Heart', (s) => s.reached >= 5, stars: 30),
    SeaGoal(
      'Find every sunken dream',
      (s) => s.dreams.length >= Sleepsea.dreams.length,
      stars: 40,
    ),
    SeaGoal('Set your first Deep Record', (s) => s.records >= 1, stars: 20),
    for (final n in [5, 10, 20, 40])
      SeaGoal('Set $n Deep Records', (s) => s.records >= n, stars: 25),
  ];

  static SeaGoal? next(SeaState s) => s.goal < all.length ? all[s.goal] : null;

  static bool ready(SeaState s) => next(s)?.done(s) ?? false;

  static double glow(SeaState s) {
    final g = next(s);
    if (g == null) return 0;
    return g.glow > 0 ? g.glow : SeaRules.glowRate(s) * 300;
  }

  static GameState claim(GameState g) {
    final s = SeaRules.of(g);
    if (!ready(s)) return g;
    final add = glow(s);
    return g.copyWith(
      stars: g.stars + next(s)!.stars,
      islands: g.islands.copyWith(
        sea: s.copyWith(
          goal: s.goal + 1,
          deepglow: s.deepglow + add,
          lifetimeGlow: s.lifetimeGlow + add,
        ),
      ),
    );
  }
}
