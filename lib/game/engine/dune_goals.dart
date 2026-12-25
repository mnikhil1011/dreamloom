import '../../config/dunes.dart';
import '../model/dunes_state.dart';
import '../model/game_state.dart';
import 'dunes.dart';

/// The Dunes' next step, one at a time (see SeaGoals).
class DuneGoal {
  const DuneGoal(this.text, this.done, {this.sand = 0, this.stars = 0});
  final String text;
  final bool Function(DunesState s) done;

  /// Glimmer sand; 0 means ten minutes of the caravans.
  final double sand;
  final int stars;
}

abstract final class DuneGoals {
  static bool _ring(DunesState s, int r) => DunesRules.reached(s) >= r;

  static final List<DuneGoal> all = [
    DuneGoal(
      'Send your first caravan',
      (s) => s.loads > 0 || s.caravans.any((c) => c.out),
      sand: 15,
    ),
    DuneGoal('Sell a load at the market', (s) => s.loads >= 1, sand: 25),
    DuneGoal(
      'Pack bigger saddlebags',
      (s) => s.level(DuneUpgrade.saddles) >= 1,
      sand: 30,
    ),
    DuneGoal('Get a second caravan', (s) => s.caravans.length >= 2, sand: 40),
    DuneGoal('Turn the Great Hourglass', (s) => s.flips >= 1, sand: 40),
    DuneGoal(
      'Open the Yawning Well',
      (s) => s.opened.contains(2),
      sand: 50,
      stars: 5,
    ),
    DuneGoal('Bring home 3 mixed loads', (s) => s.mixed >= 3, sand: 60),
    DuneGoal(
      'Send sleep sand to the town',
      (s) => s.sleepers >= 1,
      sand: 80,
      stars: 5,
    ),
    DuneGoal(
      'Dig where a sandstorm passed',
      (s) => s.finds >= 1,
      sand: 100,
      stars: 5,
    ),
    DuneGoal(
      'Hire a caravan master',
      (s) => s.level(DuneUpgrade.masters) >= 1,
      sand: 150,
    ),
    DuneGoal('Finish a contract', (s) => s.contractsDone >= 1, stars: 5),
    DuneGoal('Reach the Humming Dunes', (s) => _ring(s, 1), stars: 5),
    DuneGoal('Set up a market stall', (s) => s.level(DuneUpgrade.stalls) >= 1),
    DuneGoal(
      'Hire an oasis helper',
      (s) => s.level(DuneUpgrade.keepers) >= 1,
      stars: 10,
    ),
    DuneGoal('Reach the Glass Flats', (s) => _ring(s, 2), stars: 10),
    DuneGoal('Finish 10 contracts', (s) => s.contractsDone >= 10, stars: 10),
    DuneGoal('Answer Grain’s weekly request', (s) => s.letters >= 1, stars: 10),
    DuneGoal('Open 14 oases', (s) => s.opened.length >= 14, stars: 15),
    DuneGoal('Reach the Mirage Coast', (s) => _ring(s, 3), stars: 15),
    DuneGoal('Find 5 clues to the Sandman', (s) => _clues(s) >= 5, stars: 15),
    DuneGoal('Reach the Violet Sands', (s) => _ring(s, 4), stars: 20),
    DuneGoal('Open 24 oases', (s) => s.opened.length >= 24, stars: 25),
    DuneGoal('Reach the Edge of Morning', (s) => _ring(s, 5), stars: 30),
    DuneGoal('Find every clue', DunesRules.dunesKnown, stars: 40),
    DuneGoal('Wake the Sandman', (s) => s.awake, stars: 60),
    DuneGoal(
      'Open all 30 oases',
      (s) => s.opened.length >= Dunes.oases.length,
      stars: 60,
    ),
  ];

  static int _clues(DunesState s) => DunesRules.clues(s);

  static DuneGoal? next(DunesState s) =>
      s.goal < all.length ? all[s.goal] : null;

  static bool ready(DunesState s) => next(s)?.done(s) ?? false;

  static double sand(GameState g) {
    final goal = next(DunesRules.of(g));
    if (goal == null) return 0;
    return goal.sand > 0 ? goal.sand : DunesRules.bestRate(g) * 10;
  }

  static GameState claim(GameState g) {
    final s = DunesRules.of(g);
    if (!ready(s)) return g;
    final add = sand(g);
    return g.copyWith(
      stars: g.stars + next(s)!.stars,
      islands: g.islands.copyWith(
        dunes: s.copyWith(
          goal: s.goal + 1,
          sand: s.sand + add,
          lifetimeSand: s.lifetimeSand + add,
        ),
      ),
    );
  }
}
