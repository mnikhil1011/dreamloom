/// The Dream Diary (1.8): every helper is someone. Each new day the player
/// comes back, one of them tells what they dreamed, and the page helps the
/// whole town a little, for good.
library;

class DiaryPage {
  const DiaryPage(this.name, this.trait, this.dream);

  /// The helper, as `LoomDef.helperName` of the same number.
  final String name;

  /// Who they are, in a few words.
  final String trait;

  /// What they dreamed, in their own words.
  final String dream;
}

abstract final class Diary {
  /// Each page adds this share to all the town makes.
  static const double pageBonus = 0.01;

  /// One page per helper, in the order of `Towns.allLooms`. Add at the end
  /// only: saves count them.
  static const pages = <DiaryPage>[
    DiaryPage(
      'Pip',
      'Afraid of heights',
      'I flew over the town! Then I looked down. Then I flew very low.',
    ),
    DiaryPage(
      'Mallow',
      'Always a bit sticky',
      'It snowed sugar. I made a snowman and he let me lick his hat.',
    ),
    DiaryPage(
      'Marin',
      'Collects shells',
      'A whale asked me the way home. I said left. I hope it was left.',
    ),
    DiaryPage(
      'Bram',
      'Never forgets a face',
      'My old teddy came to tea. He says he is a mayor now.',
    ),
    DiaryPage(
      'Rook',
      'Brave, but not before breakfast',
      'I fought a dragon! He wanted a hug. So I won, I think.',
    ),
    DiaryPage(
      'Lyra',
      'Hums while she works',
      'All the frogs sang my song. The big one was flat, but so happy.',
    ),
    DiaryPage(
      'Nova',
      'Counts stars, loses count',
      'I sat on the moon with my feet in the sky. It tickles up there.',
    ),
    DiaryPage(
      'Tock',
      'Five minutes early, always',
      'I met myself from tomorrow. He says hello, and to bring a scarf.',
    ),
    DiaryPage(
      'Skip',
      'Can’t stand still',
      'I raced a seagull. We both forgot where the finish was.',
    ),
    DiaryPage(
      'Mags',
      'Feeds everyone',
      'My soup pot was as big as the sea, and nobody was hungry any more.',
    ),
    DiaryPage(
      'Beacon',
      'Sleeps with the light on',
      'A little ship was lost. I waved my lamp, and it waved back.',
    ),
    DiaryPage(
      'Coral',
      'Talks to fish',
      'The fish talked back! Mostly about the weather.',
    ),
    DiaryPage(
      'Patch',
      'Lost the map again',
      'X marked the spot. I dug and dug, and found my other sock.',
    ),
    DiaryPage(
      'Wren',
      'Knows every star by name',
      'I drove the night ferry over the clouds. Everybody got off at home.',
    ),
    DiaryPage(
      'Squall',
      'Loud, with a soft heart',
      'I was a storm in a teacup. Someone stirred in honey, and I purred.',
    ),
    DiaryPage(
      'Atlas',
      'Packs too much',
      'I went round the whole world and my bed came along.',
    ),
    DiaryPage(
      'Puff',
      'Light as a feather',
      'I bounced from cloud to cloud. The pink ones bounce best.',
    ),
    DiaryPage(
      'Tails',
      'Follows the wind',
      'I was the kite, and the kite held my string. It held on tight.',
    ),
    DiaryPage(
      'Bluey',
      'Shy, then never quiet',
      'The sky-whale let me steer. We only bumped into one star.',
    ),
    DiaryPage(
      'Fern',
      'Waters the plants twice',
      'The garden grew upside down, so I watered it from my bed.',
    ),
    DiaryPage(
      'Zip',
      'Finishes your sentences',
      'I rode a comet to the shop and back. We were out of milk.',
    ),
    DiaryPage(
      'Glim',
      'Glows when happy',
      'I painted the night green and pink, and nobody told me to stop.',
    ),
    DiaryPage(
      'Olo',
      'Gentle with small things',
      'I was so tall that birds slept in my hair. I stood still till dawn.',
    ),
    DiaryPage(
      'Selene',
      'Saves you the last slice',
      'We all had a picnic on the moon. You were there too.',
    ),
  ];
}
