/// Luma's lines: the intro story and one short lesson per system.
///
/// Every lesson has a stable string id. The engine's unlock schedule has
/// its own lesson ids; the integrator maps those to these (most are the
/// same word). Each lesson is 1–3 speech bubbles of at most 90 characters,
/// and names a [Lesson.target] hint ("station:well", "tab:shop"…) that the
/// integrator turns into a [GuideTargetResolver].
library;

/// Luma's face for a bubble.
enum LumaMood { talk, happy, point }

class LumaLine {
  const LumaLine(this.text, [this.mood = LumaMood.talk]);
  final String text;
  final LumaMood mood;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.target,
    required this.lines,
    this.doIt,
  });

  /// Stable id, e.g. `well`, `keeper_skills`, `moon_gate`.
  final String id;

  /// For the "Ask Luma" help list.
  final String title;

  /// What to point at: `station:<id>`, `district:<id>`, `tab:<id>`,
  /// `button:<id>`, `moment:<id>`, or `none` (Luma just talks).
  final String target;

  /// 1–3 bubbles.
  final List<LumaLine> lines;

  /// The "now you try" prompt shown while waiting for the player to tap
  /// the target, if the lesson asks for an action.
  final String? doIt;
}

/// Luma's lines over the four intro story frames, in order.
const introLines = [
  LumaLine(
    "Shh… the town's asleep. But its dreams have gone dim. Even the snoring sounds sad.",
  ),
  LumaLine(
    "Oh! Hello! I'm Luma, a lantern-moth. I keep the dream looms lit. Well, I used to.",
    LumaMood.happy,
  ),
  LumaLine(
    'You draw moonlight, I flap encouragingly. Together we weave the dreams back!',
  ),
  LumaLine(
    'Get every window glowing by dawn and the whole town wakes up happy. Ready?',
    LumaMood.happy,
  ),
];

/// Every lesson, by id. Keep ids stable: saves store the seen set.
const lessons = <String, Lesson>{
  'well': Lesson(
    id: 'well',
    title: 'The Moon Well',
    target: 'station:well',
    lines: [
      LumaLine('This is the Moon Well. Moonlight pools here every night.'),
      LumaLine(
        'Tap it to draw a bucket. Moonlight is what dreams are made of. Also my snacks.',
        LumaMood.happy,
      ),
    ],
    doIt: 'Tap the well!',
  ),
  'loom': Lesson(
    id: 'loom',
    title: 'Looms',
    target: 'station:loom_0',
    lines: [
      LumaLine(
        'A loom spins moonlight into dreams. This one does flying dreams.',
      ),
      LumaLine(
        'Tap it to spin. Finished dreams stack up on the porch, all fluffy.',
      ),
    ],
    doIt: 'Give the loom a spin!',
  ),
  'post': Lesson(
    id: 'post',
    title: 'The Dream Post',
    target: 'station:post',
    lines: [
      LumaLine(
        'The Dream Post delivers dreams to sleeping houses. Every one pays dreamlight.',
      ),
      LumaLine(
        "Tap it to send a round. No stamps needed. Moths can't lick stamps anyway.",
        LumaMood.happy,
      ),
    ],
    doIt: 'Send a delivery!',
  ),
  'bottleneck': Lesson(
    id: 'bottleneck',
    title: 'The slowest step',
    target: 'none',
    lines: [
      LumaLine(
        'Well, loom, post: the town earns only as fast as its slowest step.',
      ),
      LumaLine(
        'See a pile-up? Upgrade the step after it. Like unclogging a very cosy drain.',
      ),
    ],
  ),
  'upgrades': Lesson(
    id: 'upgrades',
    title: 'Upgrades',
    target: 'station:well',
    lines: [
      LumaLine(
        'Tap the arrow badge on a building to open its card and upgrade it.',
      ),
      LumaLine(
        "Watch it grow: bigger wheels, extra floors. It's like a haircut, but for houses.",
        LumaMood.happy,
      ),
    ],
  ),
  'keepers': Lesson(
    id: 'keepers',
    title: 'Helpers',
    target: 'button:hire',
    lines: [
      LumaLine(
        'Helpers run a building for you, even while you sleep. Especially then.',
      ),
      LumaLine(
        'Hire one with dreamlight. They work for warm cocoa and a nice hat.',
      ),
    ],
    doIt: 'Hire your first helper!',
  ),
  'keeper_skills': Lesson(
    id: 'keeper_skills',
    title: 'Helper skills',
    target: 'station:wellkeeper',
    lines: [
      LumaLine('Every helper has a special move. Tap a helper to use it.'),
      LumaLine(
        'The Well surge triples moonlight for 30 seconds. Then they need a little sit.',
        LumaMood.happy,
      ),
    ],
    doIt: 'Tap the helper!',
  ),
  'keeper_levels': Lesson(
    id: 'keeper_levels',
    title: 'Helper levels',
    target: 'none',
    lines: [
      LumaLine(
        'Helpers level up with their cards. Level 5: a hat. Level 10: a tool.',
      ),
      LumaLine(
        'Level 25: a glowing trim. Fashion and function. Mostly fashion.',
      ),
    ],
  ),
  'carriers': Lesson(
    id: 'carriers',
    title: 'Carriers',
    target: 'station:post',
    lines: [
      LumaLine('Carriers walk dreams from the porches to the Post.'),
      LumaLine(
        "More carriers, faster feet, bigger bags. They're sleepwalking, but in a helpful way.",
      ),
    ],
  ),
  'lantern_workshop': Lesson(
    id: 'lantern_workshop',
    title: 'The Lantern Workshop',
    target: 'station:lantern',
    lines: [
      LumaLine('The Lantern Workshop! Tap it to light a lantern.'),
      LumaLine(
        'Hang a lantern on a station and it works faster until it burns down.',
      ),
      LumaLine(
        'I am legally required to say: please do not hang lanterns on me.',
        LumaMood.happy,
      ),
    ],
    doIt: 'Light a lantern!',
  ),
  'lucid': Lesson(
    id: 'lucid',
    title: 'Lucid moments',
    target: 'moment:lucid',
    lines: [
      LumaLine(
        "A lucid bubble! Someone realised they're dreaming. Tap it before it pops.",
      ),
    ],
  ),
  'map_moments': Lesson(
    id: 'map_moments',
    title: 'Map moments',
    target: 'none',
    lines: [
      LumaLine(
        'Little things pop up all over town: stars, sleepwalkers, grumpy clouds.',
      ),
      LumaLine(
        'Tap them for treats. The map is never really asleep. Unlike everyone on it.',
      ),
    ],
  ),
  'falling_star': Lesson(
    id: 'falling_star',
    title: 'Falling stars',
    target: 'moment:falling_star',
    lines: [
      LumaLine(
        'A falling star! Catch it for a big splash of moonlight. Quick, wish later!',
      ),
    ],
    doIt: 'Catch the star!',
  ),
  'lost_sleepwalker': Lesson(
    id: 'lost_sleepwalker',
    title: 'Lost sleepwalkers',
    target: 'moment:lost_sleepwalker',
    lines: [
      LumaLine(
        'Someone wandered off in their slippers. Tap them, then tap their house.',
      ),
      LumaLine(
        'They tip in dreamlight. And sometimes in mumbled poetry.',
        LumaMood.happy,
      ),
    ],
  ),
  'jammed_loom': Lesson(
    id: 'jammed_loom',
    title: 'Jams',
    target: 'moment:jam',
    lines: [
      LumaLine(
        'Uh-oh, a jam! It slows the whole line. Tap the sparkles to un-stick it.',
      ),
    ],
    doIt: 'Clear the jam!',
  ),
  'loomworks': Lesson(
    id: 'loomworks',
    title: 'The Loomworks',
    target: 'district:loomworks',
    lines: [
      LumaLine(
        'The Loomworks! Dreams ride belts through clever machines here.',
      ),
      LumaLine(
        'The Polisher makes them worth more, the Bottler packs them in batches.',
      ),
      LumaLine(
        'The Ribboner adds a bow. Bows make everything better. Scientifically.',
        LumaMood.happy,
      ),
    ],
  ),
  'foremen': Lesson(
    id: 'foremen',
    title: 'Foremen',
    target: 'district:loomworks',
    lines: [
      LumaLine(
        'A foreman keeps a line running and clears jams. Goggles not optional.',
      ),
    ],
  ),
  'boulevard': Lesson(
    id: 'boulevard',
    title: 'Sleepwalk Boulevard',
    target: 'district:boulevard',
    lines: [
      LumaLine(
        'Sleepwalk Boulevard! The more sleepwalkers stroll by, the more you earn.',
      ),
      LumaLine(
        'Tap a sleepwalker, then their house, to guide them home for a tip.',
      ),
      LumaLine(
        'Every few minutes a parade floats by. Tap the floats for prizes!',
        LumaMood.happy,
      ),
    ],
  ),
  'night_usher': Lesson(
    id: 'night_usher',
    title: 'The Night Usher',
    target: 'district:boulevard',
    lines: [
      LumaLine(
        'The Night Usher guides sleepwalkers home for you. Very gently. With a lamp.',
      ),
    ],
  ),
  'market': Lesson(
    id: 'market',
    title: 'Market Square',
    target: 'district:market',
    lines: [
      LumaLine(
        'Market Square! Each stall sells a kind of dream. Prices drift with demand.',
      ),
      LumaLine(
        'Sell what is wanted most. I want nothing. Except maybe that lamp.',
        LumaMood.happy,
      ),
    ],
  ),
  'stallkeepers': Lesson(
    id: 'stallkeepers',
    title: 'Stallkeepers',
    target: 'district:market',
    lines: [
      LumaLine(
        'Stallkeepers sell at the best price on their own. They love a bargain.',
      ),
    ],
  ),
  'request_board': Lesson(
    id: 'request_board',
    title: 'The Request Board',
    target: 'station:board',
    lines: [
      LumaLine(
        'Townsfolk pin dream requests here. Fill one for stars and cards.',
      ),
      LumaLine(
        'Someone wants "a dream about a very polite goose". We can do that.',
        LumaMood.happy,
      ),
    ],
    doIt: 'Open the board!',
  ),
  'merchant': Lesson(
    id: 'merchant',
    title: 'The travelling merchant',
    target: 'moment:merchant',
    lines: [
      LumaLine('A travelling merchant! The offer only lasts a little while.'),
      LumaLine("Don't stare at the cart. It's shy.", LumaMood.happy),
    ],
  ),
  'hill': Lesson(
    id: 'hill',
    title: 'Stargazing Hill',
    target: 'district:hill',
    lines: [
      LumaLine(
        'Stargazing Hill. Best view in town, and the stars here fall on purpose.',
      ),
      LumaLine(
        'Catch falling stars with the telescope for moonlight and stardust.',
      ),
    ],
  ),
  'library': Lesson(
    id: 'library',
    title: 'Research',
    target: 'station:library',
    lines: [
      LumaLine(
        'The Observatory researches new ideas over real time, even while you sleep.',
      ),
      LumaLine(
        'Pick what to study next. Permanent upgrades, new tricks, fewer naps for me.',
      ),
    ],
    doIt: 'Start some research!',
  ),
  'astronomer': Lesson(
    id: 'astronomer',
    title: 'The Astronomer',
    target: 'district:hill',
    lines: [
      LumaLine(
        'The Astronomer queues research for you. Their robe has actual stars on it.',
      ),
    ],
  ),
  'nightmare_edge': Lesson(
    id: 'nightmare_edge',
    title: 'Nightmare Edge',
    target: 'district:edge',
    lines: [
      LumaLine(
        'Nightmare Edge! Little nightmares creep in from here. Tap them away.',
      ),
      LumaLine(
        'Tap to light ward-lanterns and shoo them off, for shards and stars.',
      ),
      LumaLine(
        "Ignore them and they dim nearby stations. Rude, but they're only grumpy.",
        LumaMood.point,
      ),
    ],
  ),
  'nightmares': Lesson(
    id: 'nightmares',
    title: 'Nightmares',
    target: 'moment:nightmare',
    lines: [
      LumaLine(
        'A little nightmare! Tap it until it puffs away. It is mostly bluster.',
      ),
    ],
    doIt: 'Shoo it!',
  ),
  'wardens': Lesson(
    id: 'wardens',
    title: 'Wardens',
    target: 'district:edge',
    lines: [
      LumaLine(
        'Wardens keep the ward-lanterns lit while you are busy. Brave and cosy.',
      ),
    ],
  ),
  'minigames': Lesson(
    id: 'minigames',
    title: 'Minigames',
    target: 'none',
    lines: [
      LumaLine(
        'Some buildings hold a little game. Each play is about a minute.',
      ),
      LumaLine(
        'Score bronze, silver or gold for prizes. Plays recharge over time.',
      ),
    ],
  ),
  'nightmare_run': Lesson(
    id: 'nightmare_run',
    title: 'Nightmare Run',
    target: 'station:watchtower',
    lines: [
      LumaLine(
        'Nightmare Run! I fly along the mist and you swipe me up and down.',
      ),
      LumaLine(
        'Dodge the nightmares, grab the sparks. Please dodge. I bruise like a peach.',
        LumaMood.happy,
      ),
    ],
  ),
  'bottle_nightmare': Lesson(
    id: 'bottle_nightmare',
    title: 'Bottle the Nightmare',
    target: 'station:lab',
    lines: [
      LumaLine('Trace a loop around a nightmare to catch it in a jar.'),
      LumaLine(
        'Three of a kind brew a tamed nightmare. It powers a station boost.',
      ),
    ],
  ),
  'companions': Lesson(
    id: 'companions',
    title: 'Companions',
    target: 'station:nook',
    lines: [
      LumaLine(
        'A tamed nightmare sleeps a night in the Nook and wakes up as a companion!',
      ),
      LumaLine(
        'Pets help dreams, ghosts help nightmares, guardians help everything.',
      ),
      LumaLine(
        "Pick one to follow you around. I'm not jealous. I'm a moth. We don't do that.",
        LumaMood.happy,
      ),
    ],
  ),
  'companion_feeding': Lesson(
    id: 'companion_feeding',
    title: 'Feeding companions',
    target: 'station:nook',
    lines: [
      LumaLine(
        'Feed companions to level them up to 5. Pets eat dreams, ghosts eat nightmares.',
      ),
      LumaLine('Guardians eat both. Guardians are very hungry.'),
    ],
  ),
  'moon_gate': Lesson(
    id: 'moon_gate',
    title: 'The Moon Gate',
    target: 'district:gate',
    lines: [
      LumaLine(
        "The Moon Gate! Its runes light up as the town grows. That's where dawn starts.",
      ),
      LumaLine(
        'Events and new towns open from here too. It is a very busy door.',
      ),
    ],
  ),
  'dawn': Lesson(
    id: 'dawn',
    title: 'Dawn',
    target: 'station:gate',
    lines: [
      LumaLine(
        'When the gate is ready, call the Dawn. The night resets, but you keep moonstones.',
      ),
      LumaLine(
        'Moonstones make every night after faster. Sunrise, but make it profitable.',
        LumaMood.happy,
      ),
    ],
    doIt: 'Open the Moon Gate!',
  ),
  'moon_tree': Lesson(
    id: 'moon_tree',
    title: 'The Moon Tree',
    target: 'tab:moon_tree',
    lines: [
      LumaLine(
        'Moonstones grow the Moon Tree. Each branch is a forever-upgrade.',
      ),
      LumaLine(
        "It takes weeks to fill. It's a tree. They're famously patient.",
      ),
    ],
  ),
  'cards': Lesson(
    id: 'cards',
    title: 'Helper cards',
    target: 'tab:cards',
    lines: [
      LumaLine(
        "Helper cards are your helpers' portraits. Rarity shows as a scarf colour.",
      ),
      LumaLine(
        'Cards boost helper skills. Collect duplicates to level them up.',
      ),
    ],
  ),
  'missions': Lesson(
    id: 'missions',
    title: 'Missions',
    target: 'tab:missions',
    lines: [
      LumaLine(
        'Missions are little to-dos with rewards. I wrote some. The handwriting is mine.',
      ),
    ],
  ),
  'achievements': Lesson(
    id: 'achievements',
    title: 'Achievements',
    target: 'tab:achievements',
    lines: [
      LumaLine(
        'Achievements keep track of your proudest moments. I keep a scrapbook too.',
      ),
    ],
  ),
  'rare_dreams': Lesson(
    id: 'rare_dreams',
    title: 'Rare dreams',
    target: 'none',
    lines: [
      LumaLine(
        'Sometimes a loom spins a rare dream. It sparkles. You will know.',
      ),
      LumaLine(
        'Rare dreams fill your collection and pay extra. Glimmerlings sniff them out.',
      ),
    ],
  ),
  'events': Lesson(
    id: 'events',
    title: 'Events',
    target: 'district:gate',
    lines: [
      LumaLine(
        'Lantern festivals come through the Moon Gate for a few days at a time.',
      ),
      LumaLine(
        'Special lanterns, special prizes. And the snacks are excellent.',
        LumaMood.happy,
      ),
    ],
  ),
  'towns': Lesson(
    id: 'towns',
    title: 'Other towns',
    target: 'district:gate',
    lines: [
      LumaLine(
        'At dawn the gate can take you to a new town, with its own twist.',
      ),
      LumaLine(
        'Harbour City has tides. The Sky Isles have wind. I have a small suitcase.',
      ),
    ],
  ),
  'harbour': Lesson(
    id: 'harbour',
    title: 'Harbour City',
    target: 'station:dock',
    lines: [
      LumaLine(
        'Harbour City! Ships carry the dreams here instead of the Post.',
      ),
      LumaLine(
        'High tide means bigger loads. Low tide means… smaller loads. And crabs.',
      ),
    ],
  ),
  'isles': Lesson(
    id: 'isles',
    title: 'The Sky Isles',
    target: 'station:lift',
    lines: [
      LumaLine(
        'The Sky Isles! Kites carry dreams on the Wind Lift. Wind sets the speed.',
      ),
      LumaLine(
        'Hold on to something. I mean that literally. I weigh almost nothing.',
        LumaMood.happy,
      ),
    ],
  ),
  'welcome_back': Lesson(
    id: 'welcome_back',
    title: 'Welcome back',
    target: 'none',
    lines: [
      LumaLine(
        "You're back! The helpers kept going. Look at all those porches!",
        LumaMood.happy,
      ),
      LumaLine(
        'One tap collects everything. I counted it twice. Then I napped.',
      ),
    ],
  ),
  'tonights_wish': Lesson(
    id: 'tonights_wish',
    title: "Tonight's wish",
    target: 'button:wish',
    lines: [
      LumaLine(
        "Not sure what's next? Tonight's wish always knows. Tap it and I'll fly you there.",
      ),
    ],
  ),
  'mystery_plots': Lesson(
    id: 'mystery_plots',
    title: 'Mystery plots',
    target: 'none',
    lines: [
      LumaLine(
        'See the misty bits with a "?" sign? Those are places still asleep.',
      ),
      LumaLine(
        'Grow the town and the mist rolls back. No peeking. Okay, a little peeking.',
        LumaMood.happy,
      ),
    ],
  ),
  'shop': Lesson(
    id: 'shop',
    title: 'The shop',
    target: 'tab:shop',
    lines: [
      LumaLine(
        'Stars! 30 of them buy a 2x boost in the shop: double dreamlight for 4 hours.',
      ),
      LumaLine(
        'Everything in town can be earned by playing. Pinky promise. I have six legs.',
      ),
    ],
  ),
  'ask_luma': Lesson(
    id: 'ask_luma',
    title: 'Ask Luma',
    target: 'button:help',
    lines: [
      LumaLine(
        'Forgot something? Tap here and I will explain it again. Happily. Repeatedly.',
      ),
    ],
  ),
};

/// The lessons in the order the systems unlock (for the help list).
const lessonOrder = [
  'well',
  'loom',
  'post',
  'bottleneck',
  'upgrades',
  'keepers',
  'keeper_skills',
  'carriers',
  'lantern_workshop',
  'lucid',
  'map_moments',
  'falling_star',
  'loomworks',
  'jammed_loom',
  'foremen',
  'boulevard',
  'lost_sleepwalker',
  'night_usher',
  'market',
  'stallkeepers',
  'request_board',
  'merchant',
  'hill',
  'library',
  'astronomer',
  'nightmare_edge',
  'nightmares',
  'wardens',
  'minigames',
  'nightmare_run',
  'bottle_nightmare',
  'companions',
  'companion_feeding',
  'moon_gate',
  'dawn',
  'moon_tree',
  'keeper_levels',
  'cards',
  'missions',
  'achievements',
  'rare_dreams',
  'events',
  'towns',
  'harbour',
  'isles',
  'welcome_back',
  'tonights_wish',
  'mystery_plots',
  'shop',
  'ask_luma',
];
