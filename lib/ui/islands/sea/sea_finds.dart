import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/sleepsea.dart';
import '../../../game/model/sea_state.dart';
import '../../guide/how_things_work.dart' show HowToButton;
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import 'sea_parts.dart';

/// Pages of a story found, counting from the first.
int pagesFound(SeaState s, String story) {
  var n = 0;
  for (var b = s.pages[story] ?? 0; b > 0; b >>= 1) {
    n += b & 1;
  }
  return n;
}

/// Everything found so far: sunken dreams, bedtime stories, sea
/// companions and the Deep Record.
class FindsSheet extends ConsumerWidget {
  const FindsSheet({super.key, this.story});

  /// Opens straight on this story.
  final String? story;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    return Column(
      key: const Key('finds-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Finds'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            children: [
              if (story != null) ...[
                StoryTile(
                  story: Sleepsea.storyById[story]!,
                  found: pagesFound(s, story!),
                  open: true,
                ),
                const SizedBox(height: 8),
              ],
              SeaHeading(
                tr('Sunken dreams ({0} of {1})', [
                  s.dreams.length,
                  Sleepsea.dreams.length,
                ]),
              ),
              Txt(
                tr('Find all of a layer’s dreams: the reef glows {0}% more.', [
                  (Sleepsea.dreamSetStep * 100).round(),
                ]),
                style: baloo(14, color: Palette.textDim),
              ),
              for (final (i, l) in Sleepsea.layers.indexed)
                if (i <= s.reached) _Dreams(layer: l, index: i, state: s),
              const SeaHeading('Bedtime stories'),
              for (final t in Sleepsea.stories)
                if (t.id != story && t.layer <= s.reached)
                  StoryTile(story: t, found: pagesFound(s, t.id)),
              const SeaHeading('Sea companions'),
              for (final c in Sleepsea.companions)
                SeaFriendTile(def: c, level: s.companions[c.id] ?? 0),
              if (s.records > 0) ...[
                const SeaHeading('Deep Records'),
                Txt(
                  tr(
                    'Your deepest dive: record {0}. Each one makes the reef '
                    'glow 10% more.',
                    [s.records],
                  ),
                  style: baloo(15),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Dreams extends StatelessWidget {
  const _Dreams({
    required this.layer,
    required this.index,
    required this.state,
  });

  final SeaLayer layer;
  final int index;
  final SeaState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Txt(layer.name, style: baloo(14, weight: 800, color: seaTeal)),
        for (final d in Sleepsea.dreams)
          if (d.layer == index)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Opacity(
                    opacity: state.dreams.contains(d.id) ? 1 : 0.35,
                    child: IslandPic(
                      'sea_dream',
                      height: 30,
                      silhouette: !state.dreams.contains(d.id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Txt(
                      state.dreams.contains(d.id) ? d.name : 'Not found yet',
                      style: baloo(
                        15,
                        color: state.dreams.contains(d.id)
                            ? Palette.text
                            : Palette.textDim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );
}

/// A story of five pages; a whole one is a postcard.
class StoryTile extends StatelessWidget {
  const StoryTile({
    super.key,
    required this.story,
    required this.found,
    this.open = false,
  });

  final SeaStory story;
  final int found;
  final bool open;

  @override
  Widget build(BuildContext context) => Card(
    color: found == story.pages.length
        ? const Color(0xFF45408A)
        : Palette.cardHigh,
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: ExpansionTile(
      key: Key('story-${story.id}'),
      initiallyExpanded: open,
      shape: const Border(),
      leading: IslandPic('sea_page', height: 34, silhouette: found == 0),
      title: Txt(
        found == 0 ? 'A story you have not found' : story.name,
        style: baloo(15, weight: 800),
      ),
      subtitle: Txt(
        found == story.pages.length
            ? 'The whole story: a postcard for you'
            : tr('{0} of {1} pages', [found, story.pages.length]),
        style: baloo(14, color: Palette.textDim),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, p) in story.pages.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Txt(
              i < found ? p : '…',
              style: baloo(16, height: 1.35, color: Palette.windowGlow),
            ),
          ),
      ],
    ),
  );
}

/// One sea companion: a shape until it is met.
class SeaFriendTile extends StatelessWidget {
  const SeaFriendTile({super.key, required this.def, required this.level});

  final SeaCompanionDef def;
  final int level;

  @override
  Widget build(BuildContext context) => ListTile(
    key: Key('sea-friend-${def.id}'),
    contentPadding: EdgeInsets.zero,
    leading: SizedBox(
      width: 56,
      child: IslandPic(def.id, height: 48, silhouette: level == 0),
    ),
    title: Txt(
      level == 0 ? '?' : tr('{0} · Lv {1}', [tr(def.name), level]),
      style: baloo(15, weight: 800),
    ),
    subtitle: Txt(
      level == 0
          ? tr('Someone is tangled in the kelp in {0}.', [
              tr(Sleepsea.layers[def.layer].name),
            ])
          : tr('{0} (+{1}%)', [tr(def.what), (def.step * level * 100).round()]),
      style: baloo(14, color: Palette.textDim),
    ),
  );
}

/// The Sleepsea rank and the pearls set into the looms: what this place
/// does for the town.
class RankCard extends ConsumerWidget {
  const RankCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final rank = SeaRules.rank(s);
    final top = rank >= Sleepsea.maxRank;
    final from = Sleepsea.rankNeed(rank);
    final to = Sleepsea.rankNeed(rank + 1);
    return Column(
      key: const Key('rank-card'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(tr('Sleepsea rank {0}', [rank])),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Txt(
                  tr(
                    'All the deepglow you ever gathered lifts your rank. Each '
                    'rank adds {0}% to everything the town earns.',
                    [(Sleepsea.rankStep * 100).round()],
                  ),
                  style: baloo(15),
                ),
                const SizedBox(height: 10),
                SoftBar(
                  value: top ? 1 : (s.lifetimeGlow - from) / (to - from),
                  color: seaTeal,
                  height: 12,
                ),
                const SizedBox(height: 4),
                Txt(
                  top
                      ? 'The highest rank!'
                      : tr('{0} of {1} deepglow to rank {2}', [
                          formatNumber(s.lifetimeGlow),
                          formatNumber(to),
                          rank + 1,
                        ]),
                  style: baloo(14, color: Palette.textDim).tabular,
                ),
                const SeaHeading(
                  'Pearls in the looms',
                  help: HowToButton('inlays'),
                ),
                InlayBar(state: s),
                const SizedBox(height: 10),
                Txt(
                  tr('Town income from the Sleepsea: +{0}%', [
                    ((SeaRules.inlayBonus(s) * SeaRules.rankBonus(s) - 1) * 100)
                        .round(),
                  ]),
                  key: const Key('sea-town-bonus'),
                  style: baloo(16, weight: 800, color: Palette.moonGold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// How far the next inlay level is.
class InlayBar extends StatelessWidget {
  const InlayBar({super.key, required this.state});

  final SeaState state;

  @override
  Widget build(BuildContext context) {
    final level = SeaRules.inlayLevel(state);
    final from = level == 0 ? 0.0 : Sleepsea.inlayNeed(level);
    final to = Sleepsea.inlayNeed(level + 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Txt(
          tr('Every loom +{0}% (inlay level {1})', [
            ((SeaRules.inlayBonus(state) - 1) * 100).round(),
            level,
          ]),
          key: const Key('inlay-level'),
          style: baloo(15, weight: 700),
        ),
        const SizedBox(height: 4),
        SoftBar(value: (state.inlay - from) / (to - from), height: 10),
        const SizedBox(height: 2),
        Txt(
          tr('{0} of {1} pearl points to the next level', [
            formatNumber(state.inlay),
            formatNumber(to.ceilToDouble()),
          ]),
          style: baloo(14, color: Palette.textDim).tabular,
        ),
      ],
    );
  }
}
