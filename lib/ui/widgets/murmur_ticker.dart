import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';

/// The Morning Murmur: one slim line of town news under the top bar. A
/// new headline fades in when it changes (instantly with reduced motion).
class MurmurTicker extends ConsumerWidget {
  const MurmurTicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final text = ref.watch(
      gameProvider.select((m) => Engine.murmur(m.game!, c.now)),
    );
    // New players learn the looms first; the news starts after the
    // tutorial.
    final ready = ref.watch(
      gameProvider.select(
        (m) => m.game!.tutorialStep >= GameState.tutorialDone,
      ),
    );
    if (!ready) return const SizedBox.shrink();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Flavour text on one line: at big font sizes it stops growing at
    // 1.3x (screen readers get the whole line) so the town and looms keep
    // the room.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        key: const Key('murmur'),
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: Palette.card.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x22F6C75A)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.campaign_rounded,
              size: 14,
              color: Palette.moonGold,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                label: 'Morning Murmur: $text',
                excludeSemantics: true,
                child: AnimatedSwitcher(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 700),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    text,
                    key: ValueKey(text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: baloo(12, color: Palette.textDim),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
