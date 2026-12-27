/// The folk of Dreamloom (1.9): people with a name, a wish and a bubble
/// over their heads. Four favours make a chapter; at its end something of
/// theirs stands in the world for good. Then they ask for a small thing
/// now and then, for as long as the game is played.
library;

import 'content.dart';
import 'islands.dart';
import 'stations.dart';
import 'trade.dart';

/// Saved by name.
enum Folk { dewey, pell, mossback, ondo, grain }

/// What a favour counts, from the moment it is asked.
enum FavourKind {
  /// Workers cheered on.
  cheers,

  /// Dream drops caught.
  drops,

  /// Shows seen to the end.
  shows,

  /// Goods made ([Favour.good]), spent or not.
  goods,

  /// Dives in the Sleepsea.
  dives,

  /// Divers back from a trip.
  trips,

  /// Stars harvested.
  harvests,

  /// Loads the caravans brought home.
  loads,

  /// Levels of the landmark at [Favour.at].
  landmark,
}

class Favour {
  const Favour(
    this.kind,
    this.amount,
    this.asks, {
    this.thanks = 'Oh, thank you!',
    this.good,
    this.at,
  });

  final FavourKind kind;
  final int amount;

  /// What they say when they ask, and when it is done.
  final String asks;
  final String thanks;

  final TradeGood? good;

  /// Whose landmark; null is the Great Loom.
  final IslandId? at;

  /// Where it is done: null is the town.
  IslandId? get place => switch (kind) {
    FavourKind.cheers || FavourKind.drops || FavourKind.shows => null,
    FavourKind.goods => Trade.goodOf(good!).from,
    FavourKind.dives || FavourKind.trips => IslandId.sleepsea,
    FavourKind.harvests => IslandId.stargarden,
    FavourKind.loads => IslandId.dunes,
    FavourKind.landmark => at,
  };
}

/// Four favours, and what stands in the world after the last one.
class FolkChapter {
  const FolkChapter({
    required this.keepsake,
    required this.name,
    required this.favours,
  });

  /// Its islands picture.
  final String keepsake;
  final String name;
  final List<Favour> favours;
}

class FolkDef {
  const FolkDef({
    required this.id,
    required this.name,
    required this.trait,
    required this.picture,
    required this.home,
    required this.hums,
    required this.chapters,
    required this.small,
  });

  final Folk id;
  final String name;

  /// Who they are, in a few words.
  final String trait;

  /// Under assets/3d/webp/, without the ending.
  final String picture;

  /// Null is the town.
  final IslandId? home;

  /// Whose keeper they are, in the town.
  StationId? get station => switch (id) {
    Folk.dewey => StationId.well,
    Folk.pell => StationId.post,
    _ => null,
  };

  /// What they say while they want nothing.
  final List<String> hums;
  final List<FolkChapter> chapters;

  /// The favours after the last chapter, over and over.
  final List<Favour> small;

  int get told => chapters.fold(0, (n, c) => n + c.favours.length);
}

abstract final class FolkBook {
  /// A new favour comes this long after one is done: a chapter's, and the
  /// small ones after the last chapter.
  static const int restHours = 5;
  static const int smallRestHours = 18;

  /// The Town Level at which the town's own folk start asking, once they
  /// are hired.
  static const int townFrom = 9;

  static const Reward reward = Reward(shards: 3);
  static const Reward chapterReward = Reward(
    stars: 5,
    shards: 8,
    cards: 1,
    cardRarity: Rarity.rare,
  );

  static FolkDef of(Folk f) => all[f.index];

  /// In the order of [Folk].
  static const List<FolkDef> all = [
    FolkDef(
      id: Folk.dewey,
      name: 'Dewey',
      trait: 'Keeps the well, and everyone’s secrets',
      picture: 'portraits/portrait_wellkeeper_l1',
      home: null,
      hums: [
        'Listen. The well hums when the town is happy.',
        'I dropped a secret in once. It came back up as a frog.',
        'Moonlight keeps best in a wooden bucket.',
      ],
      chapters: [
        FolkChapter(
          keepsake: 'keep_fireflies',
          name: 'A jar of fireflies',
          favours: [
            Favour(
              FavourKind.cheers,
              10,
              'Everyone looks sleepy today. Would you cheer them on?',
              thanks: 'Did you see them grin? The water got brighter too.',
            ),
            Favour(
              FavourKind.drops,
              4,
              'Little dreams are floating past. Catch a few for me?',
              thanks: 'Oh, they glow! Like fireflies when I was small.',
            ),
            Favour(
              FavourKind.goods,
              5,
              'I want to tie a lid on a jar. Is there any dream thread?',
              thanks: 'A loose knot. They should be free to go.',
              good: TradeGood.thread,
            ),
            Favour(
              FavourKind.goods,
              8,
              'One calm pearl, and they’d stay all night. Well… eight.',
              thanks: 'Look! They came by themselves. All of them.',
              good: TradeGood.pearl,
            ),
          ],
        ),
        FolkChapter(
          keepsake: 'keep_rainbow',
          name: 'A rainbow at night',
          favours: [
            Favour(
              FavourKind.drops,
              12,
              'Have you ever seen a rainbow at night? I need drops. Many!',
              thanks: 'Red, orange… this one is the colour of toast.',
            ),
            Favour(
              FavourKind.goods,
              8,
              'A rainbow needs light, and the sun is asleep. Starlight?',
              thanks: 'It’s bending! Did you see it bend?',
              good: TradeGood.starlight,
            ),
            Favour(
              FavourKind.landmark,
              2,
              'The colours keep fading. I think the Great Loom is tired.',
              thanks: 'There. It remembers blue again.',
            ),
            Favour(
              FavourKind.cheers,
              40,
              'Bring everyone out to look. Cheer them on, all of them!',
              thanks: 'I told the well my wish. It was this.',
            ),
          ],
        ),
      ],
      small: [
        Favour(FavourKind.drops, 10, 'The buckets are low. A few drops?'),
        Favour(FavourKind.cheers, 25, 'Could you cheer the others up a bit?'),
        Favour(
          FavourKind.goods,
          4,
          'My rope is wearing thin. Dream thread would do it.',
          good: TradeGood.thread,
        ),
        Favour(FavourKind.dives, 6, 'Say hello to the big water from me?'),
      ],
    ),
    FolkDef(
      id: Folk.pell,
      name: 'Pell',
      trait: 'Has never lost a letter. Almost never',
      picture: 'portraits/portrait_postmaster_l1',
      home: null,
      hums: [
        'Neither snow nor snoring stops the post.',
        'Someone wrote to the moon. I left it on a tall roof.',
        'My bag weighs nothing. Good news is light.',
      ],
      chapters: [
        FolkChapter(
          keepsake: 'keep_pigeons',
          name: 'The sleepy pigeon house',
          favours: [
            Favour(
              FavourKind.shows,
              2,
              'My pigeons are bored. What’s on at the theater tonight?',
              thanks: 'They clapped! Pigeons can’t clap. And yet.',
            ),
            Favour(
              FavourKind.goods,
              6,
              'They want a nest of dream thread. Fussy birds.',
              thanks: 'Three of them are asleep in it already.',
              good: TradeGood.thread,
            ),
            Favour(
              FavourKind.dives,
              5,
              'A letter for “the whale, down there”. Would you dive with it?',
              thanks: 'She wrote back! It’s very wet. It says “zzz”.',
            ),
            Favour(
              FavourKind.goods,
              6,
              'A bit of starlight over the door, so they find home?',
              thanks: 'All home. I counted twice.',
              good: TradeGood.starlight,
            ),
          ],
        ),
        FolkChapter(
          keepsake: 'keep_letter_tree',
          name: 'The tree of lost letters',
          favours: [
            Favour(
              FavourKind.harvests,
              20,
              'I found a sack of old letters. All of them are wishes!',
              thanks: 'Wishes grow, says Ondo. So I planted the sack.',
            ),
            Favour(
              FavourKind.loads,
              10,
              'One is for somebody in the dunes. Can the caravans ask about?',
              thanks: 'They found her. She’d waited sixty years. She laughed!',
            ),
            Favour(
              FavourKind.shows,
              6,
              'Read some out at the theater? People love old letters.',
              thanks: 'Not a dry eye. Even the pigeons.',
            ),
            Favour(
              FavourKind.landmark,
              3,
              'It’s sprouting! If only the Great Loom shone a bit more.',
              thanks: 'Leaves! And each leaf is an envelope.',
            ),
          ],
        ),
      ],
      small: [
        Favour(FavourKind.shows, 3, 'The pigeons ask what’s on tonight.'),
        Favour(FavourKind.dives, 6, 'Another letter for the whale!'),
        Favour(FavourKind.harvests, 15, 'Someone posted a wish. Grow it?'),
        Favour(FavourKind.loads, 8, 'A parcel for the dunes. Any caravans?'),
      ],
    ),
    FolkDef(
      id: Folk.mossback,
      name: 'Mossback',
      trait: 'Old as the tide, never in a hurry',
      picture: 'islands/mossback',
      home: IslandId.sleepsea,
      hums: [
        'Sit a while. The sea isn’t going anywhere.',
        'I had a hurry once. I put it down somewhere.',
        'The bell sounds well tonight.',
      ],
      chapters: [
        FolkChapter(
          keepsake: 'keep_nightlight',
          name: 'The whale’s nightlight',
          favours: [
            Favour(
              FavourKind.dives,
              4,
              'The whale can’t sleep. Dive down and wish her good night?',
              thanks: 'She blew one bubble. That means thank you.',
            ),
            Favour(
              FavourKind.trips,
              3,
              'My divers are shy. Send them out, they’ll find their courage.',
              thanks: 'Braver than they know, that lot.',
            ),
            Favour(
              FavourKind.goods,
              6,
              'A nightlight needs a wick. Your town spins the best thread.',
              thanks: 'Soft as seaweed. That will burn all night.',
              good: TradeGood.thread,
            ),
            Favour(
              FavourKind.goods,
              10,
              'Now something calm, to glow inside.',
              thanks: 'There. She’s snoring already. Hear the rhyme?',
              good: TradeGood.pearl,
            ),
          ],
        ),
        FolkChapter(
          keepsake: 'keep_library',
          name: 'The drowned library',
          favours: [
            Favour(
              FavourKind.dives,
              10,
              'There’s a library down there. The books are lonely. Visit?',
              thanks: 'One followed you home, I see.',
            ),
            Favour(
              FavourKind.goods,
              8,
              'Wet ink can only be read by starlight. Ondo has some.',
              thanks: '“Once upon a time…” Ah. That one’s mine.',
              good: TradeGood.starlight,
            ),
            Favour(
              FavourKind.landmark,
              3,
              'Make the bell shine, so readers find the door.',
              thanks: 'Two visitors already! One was a crab.',
              at: IslandId.sleepsea,
            ),
            Favour(
              FavourKind.goods,
              8,
              'Sand dries pages. Ask Grain. Nicely.',
              thanks: 'Open day and night. Mostly night.',
              good: TradeGood.sand,
            ),
          ],
        ),
      ],
      small: [
        Favour(FavourKind.dives, 6, 'The whale asks if you’ll come by.'),
        Favour(FavourKind.trips, 6, 'The divers are itching to go.'),
        Favour(
          FavourKind.goods,
          4,
          'My lamp wants a new wick.',
          good: TradeGood.thread,
        ),
        Favour(FavourKind.harvests, 12, 'I miss the stars. Grow me a few?'),
      ],
    ),
    FolkDef(
      id: Folk.ondo,
      name: 'Ondo',
      trait: 'A cloud whale who can’t keep a secret',
      picture: 'islands/ondo',
      home: IslandId.stargarden,
      hums: [
        'I know what you’re getting for your birthday. Oops.',
        'If you scratch a cloud, it rains a little. Try it!',
        'I swallowed a comet once. I hiccuped for a week.',
      ],
      chapters: [
        FolkChapter(
          keepsake: 'keep_chimes',
          name: 'The star chimes',
          favours: [
            Favour(
              FavourKind.harvests,
              6,
              'Do you know ripe stars hum? Pick some, I’ll show you!',
              thanks: 'Hmmm! That one’s a B flat.',
            ),
            Favour(
              FavourKind.goods,
              8,
              'We’re making chimes! Pearls go “plink”. Trust me.',
              thanks: 'Plink! Plink! Ooh, I can’t stop.',
              good: TradeGood.pearl,
            ),
            Favour(
              FavourKind.landmark,
              2,
              'It’s too dark to hang them. Light the old tree some more?',
              thanks: 'Now I can see what I’m bumping into.',
              at: IslandId.stargarden,
            ),
            Favour(
              FavourKind.harvests,
              20,
              'A few more stars, and we have a whole tune!',
              thanks: 'Shh, the wind’s playing. It’s our song!',
            ),
          ],
        ),
        FolkChapter(
          keepsake: 'keep_hammock',
          name: 'A hammock on the moon',
          favours: [
            Favour(
              FavourKind.goods,
              10,
              'It’s a secret: the moon would like a hammock. Thread, please!',
              thanks: 'I told nobody. Only Mossback. And the bees.',
              good: TradeGood.thread,
            ),
            Favour(
              FavourKind.harvests,
              30,
              'The moon likes star pillows. Big ones.',
              thanks: 'So fluffy! I only tried one. Two.',
            ),
            Favour(
              FavourKind.goods,
              8,
              'A pinch of hour sand, so the nap lasts longer?',
              thanks: 'One hour of nap is now a whole week. Clever!',
              good: TradeGood.sand,
            ),
            Favour(
              FavourKind.goods,
              12,
              'And starlight, to tuck her in.',
              thanks: 'She’s asleep! Don’t tell. I already told everyone.',
              good: TradeGood.starlight,
            ),
          ],
        ),
      ],
      small: [
        Favour(FavourKind.harvests, 15, 'The bees want to hear new stars!'),
        Favour(
          FavourKind.goods,
          5,
          'More pearls! More plink!',
          good: TradeGood.pearl,
        ),
        Favour(FavourKind.loads, 8, 'I dreamed of tea. Do caravans carry tea?'),
        Favour(FavourKind.cheers, 25, 'Wave at the town from me? A lot?'),
      ],
    ),
    FolkDef(
      id: Folk.grain,
      name: 'Grain',
      trait: 'Counts everything, twice',
      picture: 'islands/grain',
      home: IslandId.dunes,
      hums: [
        'Four thousand and six. Four thousand and seven…',
        'He smiled in his sleep. I wrote down the time.',
        'A minute is heavier than it looks.',
      ],
      chapters: [
        FolkChapter(
          keepsake: 'keep_kettle',
          name: 'Tea at the crossroads',
          favours: [
            Favour(
              FavourKind.loads,
              5,
              'My caravans deserve a tea break. After five more loads!',
              thanks: 'Five. I counted. Exactly five!',
            ),
            Favour(
              FavourKind.dives,
              6,
              'Tea needs water. There’s none here. There’s a whole sea…',
              thanks: 'Slightly salty. The camels love it.',
            ),
            Favour(
              FavourKind.goods,
              8,
              'And something to keep it warm. Starlight, eight drops.',
              thanks: 'Bubbling! At four minutes past forever.',
              good: TradeGood.starlight,
            ),
            Favour(
              FavourKind.loads,
              12,
              'Tell the others there’s tea. Each load is one more guest.',
              thanks: 'Twelve guests, thirteen cups. I’m so happy.',
            ),
          ],
        ),
        FolkChapter(
          keepsake: 'keep_bed',
          name: 'A bed for a small camel',
          favours: [
            Favour(
              FavourKind.goods,
              12,
              'The littlest camel can’t sleep. A blanket would help.',
              thanks: 'It’s too long. She likes it too long.',
              good: TradeGood.thread,
            ),
            Favour(
              FavourKind.landmark,
              3,
              'She’s scared of the dark. More lanterns on the road?',
              thanks: 'Now she counts them. I taught her.',
              at: IslandId.dunes,
            ),
            Favour(
              FavourKind.goods,
              12,
              'She heard that pearls sing you to sleep. Do they?',
              thanks: 'They do. I fell asleep at number nine.',
              good: TradeGood.pearl,
            ),
            Favour(
              FavourKind.loads,
              25,
              'One more long trip, so she’s good and tired.',
              thanks: 'Asleep. First time in… I didn’t count. Imagine!',
            ),
          ],
        ),
      ],
      small: [
        Favour(FavourKind.loads, 10, 'I’m at 99,990. Help me round it up?'),
        Favour(FavourKind.dives, 6, 'The kettle is empty again.'),
        Favour(
          FavourKind.goods,
          4,
          'The road is dim at the bend.',
          good: TradeGood.starlight,
        ),
        Favour(FavourKind.harvests, 12, 'How many stars are up there? Count?'),
      ],
    ),
  ];
}
