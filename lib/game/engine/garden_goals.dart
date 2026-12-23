import '../../config/stargarden.dart';
import '../model/game_state.dart';
import '../model/garden_state.dart';
import 'stargarden.dart';

/// The Stargarden's next step, one at a time (see SeaGoals).
class GardenGoal {
  const GardenGoal(this.text, this.done, {this.dust = 0, this.stars = 0});
  final String text;
  final bool Function(GardenState s) done;

  /// Stardust; 0 means ten minutes of the garden.
  final double dust;
  final int stars;
}

abstract final class GardenGoals {
  static final List<GardenGoal> all = [
    GardenGoal(
      'Plant your first star',
      (s) => s.harvests > 0 || s.plots.any((p) => p.kind != null),
      dust: 20,
    ),
    GardenGoal('Mist a growing star', (s) => s.mists >= 1, dust: 20),
    GardenGoal('Harvest 2 stars', (s) => s.harvests >= 2, dust: 40),
    GardenGoal(
      'Cross two stars in the Pollinator',
      (s) => s.crossed >= 1 || s.crosses.any((c) => c != null),
      dust: 60,
    ),
    GardenGoal(
      'Find a star nobody has seen',
      (s) => s.known.length >= 3,
      dust: 80,
      stars: 5,
    ),
    GardenGoal(
      'Mix better cloud soil',
      (s) => s.level(GardenUpgrade.soil) >= 1,
      dust: 60,
    ),
    GardenGoal(
      'Make room for two more plots',
      (s) => s.level(GardenUpgrade.plots) >= 1,
      dust: 120,
    ),
    GardenGoal(
      'Place a star in the night sky',
      (s) => s.placed.isNotEmpty,
      dust: 150,
    ),
    GardenGoal(
      'Finish your first constellation',
      (s) => GardenRules.finishedCount(s) >= 1,
      dust: 300,
      stars: 10,
    ),
    GardenGoal(
      'Hire a gardener',
      (s) => s.level(GardenUpgrade.gardener) >= 1,
      dust: 300,
    ),
    GardenGoal(
      'Send Ondo on a supply run',
      (s) => s.runsDone >= 1 || s.run != null,
    ),
    GardenGoal(
      'Build the Petalstar greenhouse',
      (s) => s.level(GardenUpgrade.greenhouse) >= 1,
      stars: 5,
    ),
    GardenGoal('Weave a star loom', (s) => s.starLooms >= 1, stars: 5),
    GardenGoal('Know 12 kinds of star', (s) => s.known.length >= 12, stars: 10),
    GardenGoal(
      'Build the Froststar greenhouse',
      (s) => s.level(GardenUpgrade.greenhouse) >= 2,
      stars: 10,
    ),
    GardenGoal('Weave 5 star looms', (s) => s.starLooms >= 5, stars: 10),
    GardenGoal('Know 24 kinds of star', (s) => s.known.length >= 24, stars: 15),
    GardenGoal(
      'Finish 4 constellations',
      (s) => GardenRules.finishedCount(s) >= 4,
      stars: 15,
    ),
    GardenGoal(
      'Build the Songstar greenhouse',
      (s) => s.level(GardenUpgrade.greenhouse) >= 4,
      stars: 15,
    ),
    GardenGoal('Know 48 kinds of star', (s) => s.known.length >= 48, stars: 20),
    GardenGoal(
      'Finish 10 constellations',
      (s) => GardenRules.finishedCount(s) >= 10,
      stars: 25,
    ),
    GardenGoal(
      'Build every greenhouse',
      (s) => s.level(GardenUpgrade.greenhouse) >= 6,
      stars: 25,
    ),
    GardenGoal('Know 72 kinds of star', (s) => s.known.length >= 72, stars: 30),
    GardenGoal(
      'Finish 18 constellations',
      (s) => GardenRules.finishedCount(s) >= 18,
      stars: 40,
    ),
    GardenGoal(
      'Fill the Starbook: all 96 kinds',
      (s) => s.known.length >= Stargarden.kindCount,
      stars: 60,
    ),
    GardenGoal(
      'Light the whole sky',
      (s) => GardenRules.finishedCount(s) >= Stargarden.sky.length,
      stars: 60,
    ),
  ];

  static GardenGoal? next(GardenState s) =>
      s.goal < all.length ? all[s.goal] : null;

  static bool ready(GardenState s) => next(s)?.done(s) ?? false;

  static double dust(GameState g) {
    final goal = next(GardenRules.of(g));
    if (goal == null) return 0;
    return goal.dust > 0 ? goal.dust : GardenRules.dustRate(g) * 600;
  }

  static GameState claim(GameState g) {
    final s = GardenRules.of(g);
    if (!ready(s)) return g;
    final add = dust(g);
    return g.copyWith(
      stars: g.stars + next(s)!.stars,
      islands: g.islands.copyWith(
        garden: s.copyWith(
          goal: s.goal + 1,
          dust: s.dust + add,
          lifetimeDust: s.lifetimeDust + add,
        ),
      ),
    );
  }
}
