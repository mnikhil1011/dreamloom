import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/stargarden.dart';
import '../../game/model/game_state.dart';
import '../guide/luma_bubble.dart';
import '../widgets/txt.dart';
import 'island_art.dart';

/// The story of the islands, in single lines by whoever keeps them. A
/// line belongs to how far the player has come there, so the story moves
/// on as they do.
abstract final class KeeperLines {
  static const Map<IslandId, (String picture, String name, List<String> lines)>
  all = {
    IslandId.sleepsea: (
      'mossback',
      'Mossback',
      [
        'Hush… the oldest dreams sank here, when the town forgot them.',
        'Hear the bell? Somebody still rings it, down in the drowned tower.',
        'A whale slept beside me for a hundred years. It snores in rhyme.',
        'Whole bedrooms lie down there, lamps on, waiting for their sleepers.',
        'The Inkmare isn’t cruel. It only wants a bedtime story.',
        'The Heart. It has dreamed of a visitor, all this while. Of you.',
      ],
    ),
    IslandId.stargarden: (
      'ondo',
      'Ondo',
      [
        'Wishes nobody made any more went to seed up here. Lucky for us!',
        'You drew the sky a picture! It had been blank for ages.',
        'The old tree lit a lamp last night. Its first since I was small.',
        'They can see your stars from the town. Children are wishing again.',
        'Far below, sand has begun to run. Somebody turned over in his sleep.',
        'I carried your stars past the edge of the sky. They sang all the way.',
      ],
    ),
    IslandId.dunes: (
      'grain',
      'Grain',
      [
        'The Sandman nodded off at work. Time has been piling up ever since.',
        'The caravans found the old road! It was under all the Tuesdays.',
        'Did you see the great glass move? I counted. One whole second!',
        'He talks in his sleep now. He asked who has been sweeping.',
        'Every hour that was lost is out here somewhere. Mind your step.',
      ],
    ),
  };

  /// How far the story has come at [id].
  static int step(GameState g, IslandId id) {
    final n = switch (id) {
      IslandId.sleepsea => SeaRules.deepestLayer(SeaRules.of(g)),
      IslandId.stargarden => GardenRules.finishedCount(g.islands.garden),
      IslandId.dunes => DunesRules.reached(DunesRules.of(g)),
    };
    return n.clamp(0, all[id]!.$3.length - 1);
  }
}

/// The lines already told since the app was opened: each is said once.
final keeperLinesTold = Provider<Set<(IslandId, int)>>((_) => {});

/// The keeper says their line a moment after the player arrives, or when
/// the story moves on. A tap or a few seconds, and it is gone.
class KeeperLine extends ConsumerStatefulWidget {
  const KeeperLine(this.id, {super.key});
  final IslandId id;

  @override
  ConsumerState<KeeperLine> createState() => _KeeperLineState();
}

class _KeeperLineState extends ConsumerState<KeeperLine>
    with SingleTickerProviderStateMixin {
  /// A second of quiet, then in, a while to read, and out.
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed && mounted) {
            setState(() => _saying = null);
          }
        });
  int? _saying;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tell(int step) {
    if (!mounted || !ref.read(keeperLinesTold).add((widget.id, step))) return;
    setState(() => _saying = step);
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(
      gameProvider.select(
        (m) =>
            m.welcomeBack == null ? KeeperLines.step(m.game!, widget.id) : null,
      ),
    );
    if (step != null &&
        !ref.read(keeperLinesTold).contains((widget.id, step))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tell(step));
    }
    final saying = _saying;
    if (saying == null) return const SizedBox.shrink();
    final (picture, name, lines) = KeeperLines.all[widget.id]!;
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final v = _c.value;
        final inn = Curves.easeOutBack.transform(
          ((v - 0.12) / 0.05).clamp(0.0, 1.0),
        );
        final out = 1 - ((v - 0.96) / 0.04).clamp(0.0, 1.0);
        if (v < 0.12) return const SizedBox.shrink();
        return Opacity(
          opacity: (still ? 1.0 : inn.clamp(0.0, 1.0)) * out,
          child: still
              ? child
              : Transform.scale(
                  scale: 0.8 + 0.2 * inn,
                  alignment: Alignment.topLeft,
                  child: child,
                ),
        );
      },
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: Semantics(
            container: true,
            button: true,
            excludeSemantics: true,
            label: '${tr(name)}: ${tr(lines[saying])}',
            onTap: () => setState(() => _saying = null),
            child: GestureDetector(
              key: const Key('keeper-line'),
              onTap: () => setState(() => _saying = null),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IslandPic(picture, height: 64),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 270),
                      child: SpeechBubble(
                        tailUp: true,
                        child: Txt(
                          lines[saying],
                          style: baloo(
                            15,
                            weight: 700,
                            color: Palette.skyTop,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
