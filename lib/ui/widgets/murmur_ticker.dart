import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/calm.dart';
import '../home/chip_dismissals.dart';
import 'common.dart';
import '../../ui/widgets/txt.dart';

/// The Morning Murmur: one slim line of town news under the top bar. Each
/// new headline shows for [showFor], then folds into the goals button
/// (1.5). An X or a swipe turns the news off; Settings has "Town news".
class MurmurTicker extends ConsumerStatefulWidget {
  const MurmurTicker({super.key});

  /// Shorter screens leave the news out: the map needs the room.
  static const double minScreenHeight = 640;

  static const Duration showFor = Duration(seconds: 6);

  /// Whether the town has news yet: new players learn the looms first.
  static bool ready(GameState g) => Calm.news(g);

  @override
  ConsumerState<MurmurTicker> createState() => _MurmurTickerState();
}

class _MurmurTickerState extends ConsumerState<MurmurTicker> {
  Timer? _timer;
  String? _timing;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final text = ref.watch(
      gameProvider.select((m) => Engine.murmur(m.game!, c.now)),
    );
    final ready = ref.watch(
      gameProvider.select((m) => MurmurTicker.ready(m.game!)),
    );
    final closed = ref.watch(
      chipDismissalsProvider.select(
        (m) =>
            m.containsKey(ChipDismissals.news) ||
            m[ChipDismissals.seenNews] == text,
      ),
    );
    if (!ready || closed) {
      _timer?.cancel();
      _timing = null;
      return const SizedBox.shrink();
    }
    if (_timing != text) {
      _timing = text;
      _timer?.cancel();
      _timer = Timer(MurmurTicker.showFor, () {
        if (!mounted) return;
        ref
            .read(chipDismissalsProvider.notifier)
            .dismiss(ChipDismissals.seenNews, text);
      });
    }
    void close() => ref.read(chipDismissalsProvider.notifier).showNews(false);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // At big font sizes it stops growing at 1.3x so the town keeps room.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Dismissible(
        key: const Key('murmur'),
        direction: DismissDirection.horizontal,
        onDismissed: (_) => close(),
        // A 48 dp row, so the X is easy to hit.
        child: Stack(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              margin: const EdgeInsets.fromLTRB(10, 4, 10, 4),
              padding: const EdgeInsets.fromLTRB(10, 3, 38, 3),
              decoration: BoxDecoration(
                color: Palette.card.withValues(alpha: 0.94),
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
                      label: tr('Morning Murmur: {0}', [text]),
                      excludeSemantics: true,
                      child: AnimatedSwitcher(
                        duration: still
                            ? Duration.zero
                            : const Duration(milliseconds: 700),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [...previous, ?current],
                        ),
                        child: Txt(
                          text,
                          key: ValueKey(text),
                          // The whole line, never cut off (1.5).
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: baloo(14, height: 1.2),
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
