import '../../config/sleepsea.dart';
import '../model/game_state.dart';
import 'sleepsea.dart';

/// What an action in the Sleepsea brought home, read off the two games
/// before and after it: what the player is told is exactly what they got.
class SeaHaul {
  SeaHaul.between(GameState a, GameState b)
    : pearls = [
        for (var i = 0; i < Sleepsea.pearls.length; i++)
          SeaRules.of(b).pearls[i] - SeaRules.of(a).pearls[i],
      ],
      glow = SeaRules.of(b).lifetimeGlow - SeaRules.of(a).lifetimeGlow,
      dreams = [
        for (final d in Sleepsea.dreams)
          if (SeaRules.of(b).dreams.contains(d.id) &&
              !SeaRules.of(a).dreams.contains(d.id))
            d,
      ],
      stories = [
        for (final s in Sleepsea.stories)
          if ((SeaRules.of(b).pages[s.id] ?? 0) >
              (SeaRules.of(a).pages[s.id] ?? 0))
            s,
      ],
      friends = [
        for (final c in Sleepsea.companions)
          if ((SeaRules.of(b).companions[c.id] ?? 0) >
              (SeaRules.of(a).companions[c.id] ?? 0))
            c,
      ],
      crewCards = [
        for (final c in Sleepsea.crew)
          if (a.cards[c.id] != b.cards[c.id]) c,
      ],
      seeds = [
        for (final k in b.islands.garden.seeds.keys)
          for (
            var n = a.islands.garden.seedsOf(k);
            n < b.islands.garden.seedsOf(k);
            n++
          )
            k,
      ],
      whales = SeaRules.of(b).whales - SeaRules.of(a).whales,
      stars = b.stars - a.stars,
      shards = b.shards - a.shards;

  /// How many more of each grade.
  final List<int> pearls;
  final double glow;
  final List<SunkenDream> dreams;

  /// Stories with a new page.
  final List<SeaStory> stories;
  final List<SeaCompanionDef> friends;
  final List<SeaCrewDef> crewCards;

  /// Kinds of star whose seeds came up.
  final List<int> seeds;
  final int whales;
  final int stars;
  final int shards;

  int get pearlCount => pearls.fold(0, (a, b) => a + b);
  bool get empty =>
      pearlCount == 0 &&
      glow == 0 &&
      dreams.isEmpty &&
      stories.isEmpty &&
      friends.isEmpty &&
      crewCards.isEmpty &&
      seeds.isEmpty &&
      whales == 0;
}
