import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/chip_dismissals.dart';
import 'common.dart';

/// The Morning Murmur: one slim line of town news under the top bar. A
/// new headline fades in when it changes (instantly with reduced motion).
/// An X or a swipe closes it for good; Settings has "Town news".
class MurmurTicker extends ConsumerWidget {
  const MurmurTicker({super.key});

  /// Shorter screens leave the news out: the map needs the room.
  static const double minScreenHeight = 640;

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
    final closed = ref.watch(
      chipDismissalsProvider.select((m) => m.containsKey(ChipDismissals.news)),
    );
    if (!ready || closed) return const SizedBox.shrink();
    void close() => ref.read(chipDismissalsProvider.notifier).showNews(false);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Flavour text on one line: at big font sizes it stops growing at
    // 1.3x (screen readers get the whole line) so the town and looms keep
    // the room.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Dismissible(
        key: const Key('murmur'),
        direction: DismissDirection.horizontal,
        onDismissed: (_) => close(),
        // A slim bar in a 48 dp row, so the X is easy to hit.
        child: Stack(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 28),
              margin: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              padding: const EdgeInsets.fromLTRB(10, 3, 38, 3),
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
            Positioned(
              right: 10,
              top: 0,
              bottom: 0,
              width: 48,
              child: CloseX(onTap: close),
            ),
          ],
        ),
      ),
    );
  }
}
