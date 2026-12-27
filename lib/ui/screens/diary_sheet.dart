import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/diary.dart';
import '../../config/saga.dart';
import '../../config/towns.dart';
import '../../game/engine/diary.dart';
import '../../game/engine/saga.dart';
import '../islands/island_art.dart';
import '../islands/saga_scene.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

Color _coat(int page) => Color(Towns.allLooms[page].color);

/// One page: who dreamed, and what (1.8). Shown by itself on the morning
/// it is written, and from the diary whenever one likes.
class DiaryPageDialog extends ConsumerWidget {
  const DiaryPageDialog({super.key, required this.page, this.browse = false});

  final int page;

  /// Opened from the diary: closing just closes it.
  final bool browse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Diary.pages[page];
    void close() => browse
        ? Navigator.of(context).maybePop()
        : ref.read(gameProvider.notifier).closeDiary();
    return GameDialog(
      title: tr('{0} had a dream', [p.name]),
      onClose: close,
      centreActions: true,
      content: Column(
        key: const Key('diary-page'),
        mainAxisSize: MainAxisSize.min,
        children: [
          HelperPortrait(color: _coat(page), size: 104),
          Txt(
            p.trait,
            textAlign: TextAlign.center,
            style: baloo(15, weight: 700, color: Palette.windowGlow),
          ),
          const SizedBox(height: 10),
          // The dream itself, on a page as soft as a cloud.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFBF2), Color(0xFFF1E4FF)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _coat(page), width: 2.5),
            ),
            child: Txt(
              p.dream,
              textAlign: TextAlign.center,
              style: baloo(17, weight: 700, color: const Color(0xFF35276E)),
            ),
          ),
          const SizedBox(height: 10),
          Txt(
            tr('The town earns +{0}% more, for good', [
              (Diary.pageBonus * 100).round(),
            ]),
            textAlign: TextAlign.center,
            style: baloo(16, weight: 800, color: Palette.moonGold),
          ),
        ],
      ),
      actions: [
        PopButton(
          key: const Key('diary-close'),
          minWidth: 150,
          maxWidth: 220,
          onPressed: close,
          child: const Txt('Sweet!'),
        ),
      ],
    );
  }
}

/// All the pages so far; the rest are shapes of who is still to tell.
class DiarySheet extends ConsumerWidget {
  const DiarySheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(gameProvider.select((m) => DiaryRules.pages(m.game!)));
    return Column(
      key: const Key('diary-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetTitle('Dream Diary'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 12),
            children: [
              const _StorySoFar(),
              Txt(
                n >= Diary.pages.length
                    ? 'Everyone told their dream!'
                    : 'Every new day, somebody tells you what they dreamed.',
                style: baloo(15, color: Palette.textDim),
              ),
              const SizedBox(height: 8),
              SoftBar(
                value: n / Diary.pages.length,
                color: Palette.rose,
                height: 10,
              ),
              const SizedBox(height: 4),
              Txt(
                tr('{0} of {1} pages: the town earns +{2}%', [
                  n,
                  Diary.pages.length,
                  (n * Diary.pageBonus * 100).round(),
                ]),
                style: baloo(15, weight: 800, color: Palette.moonGold),
              ),
              const SizedBox(height: 10),
              TileGrid(
                children: [
                  for (var i = 0; i < Diary.pages.length; i++)
                    PicTile(
                      key: Key('diary-$i'),
                      accent: _coat(i),
                      onTap: i >= n
                          ? null
                          : () => showGameDialog<void>(
                              context,
                              (_) => DiaryPageDialog(page: i, browse: true),
                            ),
                      picture: HelperPortrait(
                        color: _coat(i),
                        size: 84,
                        silhouette: i >= n,
                      ),
                      name: i < n ? Diary.pages[i].name : '?',
                      line: i < n ? Diary.pages[i].trait : null,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The season's story as far as it was told (1.9): a tap plays a scene
/// again. The next one is a dark shape.
class _StorySoFar extends ConsumerWidget {
  const _StorySoFar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(gameProvider.select((m) => SagaRules.heard(m.game!)));
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      key: const Key('story-so-far'),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Txt(
            'The story so far',
            style: baloo(18, weight: 800, color: Palette.moonGold),
          ),
          const SizedBox(height: 6),
          TileGrid(
            children: [
              for (final (i, s) in Saga.scenes.take(n + 1).indexed)
                PicTile(
                  key: Key('story-$i'),
                  accent: Palette.moonGold,
                  onTap: i < n
                      ? () => SagaPage.open(context, s, again: true)
                      : null,
                  picture: IslandPic(
                    s.stage,
                    height: 84,
                    silhouette: i >= n || s.shadow,
                    mist: const Color(0xFF9C8CE0),
                  ),
                  name: i < n ? s.title : '?',
                  line: tr('Chapter {0}', [s.chapter]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
