/// The season's story (1.9): the Great Loom is fraying, and somebody small
/// is pulling the threads. A dozen short scenes, each told by whoever saw
/// it; the bubble over their head turns golden when there is one to tell.
library;

import 'folk.dart';
import 'islands.dart';

/// Who speaks in a scene.
enum Voice { luma, dewey, pell, mossback, ondo, grain, sandman, nib }

/// What stands in the middle of a scene.
class SagaScene {
  const SagaScene({
    required this.id,
    required this.chapter,
    required this.title,
    required this.teller,
    required this.stage,
    required this.lines,
    this.townLevel = 0,
    this.visited,
    this.landmark,
    this.shadow = false,
  });

  /// Named in analytics; the save counts scenes, so only add at the end.
  final String id;

  /// 1 to 4 (docs/DIRECTION.md).
  final int chapter;
  final String title;

  /// Over whose head the bubble waits; null: at the Great Loom.
  final Folk? teller;

  /// An islands picture, or one with a folder.
  final String stage;

  /// The picture shows as a dark shape: nobody knows yet who it is.
  final bool shadow;
  final List<(Voice, String)> lines;

  // What has to be true before it is told.
  final int townLevel;
  final IslandId? visited;

  /// (Whose, null for the Great Loom; the level.)
  final (IslandId?, int)? landmark;
}

abstract final class Saga {
  static const List<String> chapters = [
    'The town that forgot',
    'The sleeping sea',
    'The garden above',
    'The hour that stopped',
  ];

  /// Gems for hearing a scene, and for the last one.
  static const int gems = 3;
  static const int lastGems = 20;

  static String nameOf(Voice v) => switch (v) {
    Voice.luma => 'Luma',
    Voice.dewey => 'Dewey',
    Voice.pell => 'Pell',
    Voice.mossback => 'Mossback',
    Voice.ondo => 'Ondo',
    Voice.grain => 'Grain',
    Voice.sandman => 'The Sandman',
    Voice.nib => 'Nib',
  };

  static const String _nightmare = 'nib';

  static const List<SagaScene> scenes = [
    SagaScene(
      id: 'loose_thread',
      chapter: 1,
      title: 'A loose thread',
      teller: Folk.dewey,
      stage: 'trade_thread',
      townLevel: 5,
      lines: [
        (Voice.dewey, 'Look what was in my bucket. A piece of the night!'),
        (Voice.luma, 'That’s dream thread. It belongs up in the sky…'),
        (Voice.dewey, 'So who pulled it out?'),
      ],
    ),
    SagaScene(
      id: 'odd_letter',
      chapter: 1,
      title: 'A letter from nobody',
      teller: Folk.pell,
      stage: 'props/goods_letter',
      townLevel: 9,
      lines: [
        (Voice.pell, 'A letter came. No stamp. No name. Just four words.'),
        (Voice.pell, '“Please dream of me.”'),
        (Voice.luma, 'The writing is so small. And it’s been crying.'),
      ],
    ),
    SagaScene(
      id: 'out_to_sea',
      chapter: 1,
      title: 'Out to sea',
      teller: Folk.dewey,
      stage: 'dream_boat',
      townLevel: 11,
      lines: [
        (Voice.dewey, 'I followed the thread. It goes on, right over the sea!'),
        (Voice.luma, 'Then so do we. Somebody out there is sad.'),
        (Voice.dewey, 'Take a scarf. And come back.'),
      ],
    ),
    SagaScene(
      id: 'the_great_loom',
      chapter: 2,
      title: 'What hangs above the clouds',
      teller: Folk.mossback,
      stage: 'great_loom_0',
      visited: IslandId.sleepsea,
      lines: [
        (Voice.mossback, 'Look up some time. That’s the Great Loom.'),
        (Voice.mossback, 'It weaves the night. And it is coming undone.'),
        (Voice.luma, 'If we light the old places again, will it hold?'),
        (Voice.mossback, 'For a while. Unless someone keeps pulling.'),
      ],
    ),
    SagaScene(
      id: 'bell_ringer',
      chapter: 2,
      title: 'Who rings the bell?',
      teller: Folk.mossback,
      stage: _nightmare,
      shadow: true,
      landmark: (IslandId.sleepsea, 5),
      lines: [
        (Voice.mossback, 'With the lamps lit, I saw who rings the bell.'),
        (Voice.luma, 'Who? A ghost? A crab?'),
        (
          Voice.mossback,
          'Small. Round. It ran off, and it was dragging a '
              'thread.',
        ),
      ],
    ),
    SagaScene(
      id: 'the_drawing',
      chapter: 2,
      title: 'A drawing on the wall',
      teller: Folk.mossback,
      stage: 'sea_bedroom',
      landmark: (IslandId.sleepsea, 9),
      lines: [
        (Voice.mossback, 'It lived here. There’s a drawing on the wall.'),
        (Voice.luma, 'A child, asleep. And someone small beside the bed…'),
        (Voice.mossback, '…waving. Nobody in the picture waves back.'),
      ],
    ),
    SagaScene(
      id: 'cant_keep_it',
      chapter: 3,
      title: 'Ondo can’t keep a secret',
      teller: Folk.ondo,
      stage: _nightmare,
      shadow: true,
      visited: IslandId.stargarden,
      lines: [
        (Voice.ondo, 'I promised not to tell. So: it’s a NIGHTMARE!'),
        (Voice.luma, 'But nightmares are big and loud.'),
        (Voice.ondo, 'Not this one. It says sorry to the flowers.'),
      ],
    ),
    SagaScene(
      id: 'tiny_blanket',
      chapter: 3,
      title: 'The tiny blanket',
      teller: Folk.ondo,
      stage: 'trade_thread',
      landmark: (IslandId.stargarden, 5),
      lines: [
        (Voice.ondo, 'It left this under the lamp tree. It’s knitted!'),
        (Voice.luma, 'A blanket, made of night. Only the size of my wing.'),
        (Voice.ondo, 'It isn’t breaking the Loom. It’s making something.'),
      ],
    ),
    SagaScene(
      id: 'overheard',
      chapter: 3,
      title: 'Overheard at the tree',
      teller: Folk.ondo,
      stage: _nightmare,
      shadow: true,
      landmark: (IslandId.stargarden, 9),
      lines: [
        (Voice.ondo, 'It talks to the lamps at night. I listened. Oops.'),
        (Voice.ondo, '“They all chase me. Nobody ever dreams of me nicely.”'),
        (Voice.luma, 'We chased it too, Ondo. So many times.'),
      ],
    ),
    SagaScene(
      id: 'one_missing',
      chapter: 4,
      title: 'One missing',
      teller: Folk.grain,
      stage: 'great_glass_1',
      visited: IslandId.dunes,
      lines: [
        (Voice.grain, 'I count every dream. One nightmare is missing.'),
        (
          Voice.grain,
          'It was due in someone’s sleep years ago. It never '
              'dared.',
        ),
        (Voice.luma, 'Does it have a name?'),
        (Voice.grain, 'Nobody ever asked. I should have asked.'),
      ],
    ),
    SagaScene(
      id: 'the_name',
      chapter: 4,
      title: 'He talks in his sleep',
      teller: Folk.grain,
      stage: 'sandman_asleep',
      landmark: (IslandId.dunes, 5),
      lines: [
        (Voice.grain, 'Shh. He’s saying something.'),
        (Voice.sandman, '…Nib… come in, little Nib… it’s cold out…'),
        (Voice.luma, 'Nib. So that’s your name.'),
      ],
    ),
    SagaScene(
      id: 'caught',
      chapter: 4,
      title: 'Nib',
      teller: null,
      stage: _nightmare,
      landmark: (null, 5),
      lines: [
        (Voice.nib, 'Don’t chase me! I’ll put the threads back. Most of them.'),
        (Voice.luma, 'We won’t chase you. What are you making, Nib?'),
        (Voice.nib, 'A dream. With me in it. Nobody else would.'),
      ],
    ),
    SagaScene(
      id: 'invited',
      chapter: 4,
      title: 'An invitation',
      teller: null,
      stage: 'map_town',
      landmark: (null, 12),
      lines: [
        (Voice.luma, 'Nib? The whole town is going to sleep now.'),
        (Voice.luma, 'And they’ve all promised to dream of you.'),
        (Voice.nib, 'Of… me? What if I’m scary?'),
        (Voice.luma, 'Then be a little scary. We’ll hold hands.'),
      ],
    ),
    SagaScene(
      id: 'whole_again',
      chapter: 4,
      title: 'The Great Loom, whole again',
      teller: null,
      stage: 'great_loom_2',
      landmark: (null, 20),
      lines: [
        (Voice.nib, 'I tied the last knot myself. See? It holds.'),
        (Voice.nib, 'There are others like me. Lots. They’re shy.'),
        (Voice.luma, 'What would they like best?'),
        (Voice.nib, 'A stage. And someone who claps.'),
      ],
    ),
  ];
}
