/// The Morning Murmur: the town paper's dream headlines. Placeholders are
/// filled from the player's game: {helper} (a hired helper's name), {town},
/// {level}, {loom} (a working loom's name), {moonstones}, {dreams} (rare
/// dreams found).
library;

/// When a headline may run.
enum MurmurWhen {
  always,
  grownTown,
  hasHelper,
  inVillage,
  inHarbour,
  inIsles,
  hasRareDream,
  bigTown,
  boosted,
}

class Murmur {
  const Murmur(this.text, [this.when = MurmurWhen.always]);

  final String text;
  final MurmurWhen when;
}

abstract final class Murmurs {
  /// A new headline every this many minutes.
  static const int changeMinutes = 180;

  /// "Big town" headlines need at least this Town Level.
  static const int grownLevel = 5;
  static const int bigLevel = 15;

  static const List<Murmur> all = [
    Murmur('Local cat dreams of being a slightly larger cat'),
    Murmur('Man dreams he finally finds the end of the sellotape'),
    Murmur('Toddler dreams entire night about one (1) really good stick'),
    Murmur('Grandmother wins dream baking contest; judges were all spoons'),
    Murmur('Dog dreams the postman was, in fact, a friend all along'),
    Murmur('Area teenager dreams of a tidy room, wakes up confused'),
    Murmur('Goldfish dreams of a castle; castle also dreams of goldfish'),
    Murmur('Woman dreams she remembered why she came into the kitchen'),
    Murmur('Night bus driver dreams every light is green, smiles at work'),
    Murmur('Sleeping baby dreams of milk, achieves it'),
    Murmur('Retired sailor dreams of a sea made of warm soup'),
    Murmur('Owl dreams of sleeping at night like everybody else'),
    Murmur('Garden gnome dreams of a short holiday. Comes back tanned'),
    Murmur('Librarian dreams of a book that shushes the readers'),
    Murmur('Hedgehog dreams of a hug with no complications'),
    Murmur('Tired dad dreams of a nap. Inside the dream: another nap'),
    Murmur('Snowman dreams of summer, wisely decides not to go'),
    Murmur('Pigeon dreams of a whole uneaten sandwich, weeps with joy'),
    Murmur('Choir of frogs dreams in perfect four-part harmony'),
    Murmur('Shy boy dreams he said hello. Tomorrow, he might'),
    Murmur('Local teapot dreams of a quiet afternoon. Gets one'),
    Murmur('Dream weather: light drizzle of marshmallows, clearing by dawn'),
    Murmur('Moon reports record turnout of sleepers; thanks everyone'),
    Murmur('Sock drawer dreams all its socks found their partners'),
    Murmur('Old oak dreams of the acorn it once was, feels proud'),
    Murmur('Shopkeeper dreams the till balanced first time'),
    Murmur('Night owl and early bird share one dream, agree to disagree'),
    Murmur('Child dreams of flying; mother dreams child landed safely'),
    Murmur('Kettle dreams of whistling a whole symphony'),
    Murmur('Sleepy mayor dreams of a meeting that could have been a nap'),
    Murmur('Small dog dreams it is large. Large dog dreams it is a lap dog'),
    Murmur('Fox dreams of being invited in for tea, minds its manners'),
    Murmur('Bakery reports dreams smell faintly of cinnamon this week'),
    Murmur('Grumpy neighbour dreams of a parade in his honour, waves'),
    Murmur('Moth dreams of a lamp that loves it back'),
    Murmur('Fish dreams of a bicycle. Experts baffled'),
    Murmur('Twins have the same dream, argue about who had it first'),
    Murmur('Stuffed bear dreams it went on all the adventures too'),
    Murmur(
      'Dream forecast: 80% chance of being late for a test you never took',
    ),
    Murmur('Rain cloud dreams of being a fluffy one, just for a day'),
    Murmur('Town clock dreams of five more minutes'),
    Murmur('A sleeping crow dreams of something shiny and kind'),
    Murmur('Sleepers agree: the stairs in dreams have too many steps'),
    Murmur('Nightmare caught trying to sneak in, says sorry, leaves'),
    Murmur('Local man dreams of a sandwich so tall it needs a ladder'),
    Murmur('Turtle dreams it won the race again; it was not close'),
    Murmur(
      '{helper} the helper dreams of a well-earned cup of cocoa',
      MurmurWhen.hasHelper,
    ),
    Murmur(
      '{helper} spotted humming at the loom; dreams 10% cosier',
      MurmurWhen.hasHelper,
    ),
    Murmur(
      'Townsfolk thank {helper} for last night\'s fine dreams',
      MurmurWhen.hasHelper,
    ),
    Murmur('{loom} running so well the town slept in', MurmurWhen.hasHelper),
    Murmur(
      'Town Level {level} and counting: the rooster asks for a raise',
      MurmurWhen.grownTown,
    ),
    Murmur(
      'Sunrise review: "{level} out of {level}, would rise again"',
      MurmurWhen.grownTown,
    ),
    Murmur(
      'Moonstone polishers report {moonstones} stones and sore elbows',
      MurmurWhen.grownTown,
    ),
    Murmur(
      'Night owls form union at Town Level {level}; demand more cushions',
      MurmurWhen.bigTown,
    ),
    Murmur(
      'Dreamloom Village bakers dream of bread that rises itself',
      MurmurWhen.inVillage,
    ),
    Murmur(
      'Village well dreams it is a wishing well. Wishes granted: one',
      MurmurWhen.inVillage,
    ),
    Murmur(
      'Harbour gulls dream of chips; chips dream of escape',
      MurmurWhen.inHarbour,
    ),
    Murmur(
      'High tide brings a crate of dreams and one confused crab',
      MurmurWhen.inHarbour,
    ),
    Murmur(
      'Lighthouse dreams of a night off; boats kindly stay home',
      MurmurWhen.inHarbour,
    ),
    Murmur(
      'Floating Isles: kite stuck in a cloud, cloud says it is fine',
      MurmurWhen.inIsles,
    ),
    Murmur(
      'Sky-whale sighting over the Isles; whale also sighted us',
      MurmurWhen.inIsles,
    ),
    Murmur('Isle winds carry a lullaby three islands over', MurmurWhen.inIsles),
    Murmur(
      'Collectors buzzing: {dreams} rare dreams found so far',
      MurmurWhen.hasRareDream,
    ),
    Murmur(
      'Museum of Rare Dreams adds wing number {dreams}',
      MurmurWhen.hasRareDream,
    ),
    Murmur(
      'Double-dream night! Sleepers report twice the sparkle',
      MurmurWhen.boosted,
    ),
    Murmur('{town} sleeps soundly; weavers take the credit, modestly'),
  ];
}
