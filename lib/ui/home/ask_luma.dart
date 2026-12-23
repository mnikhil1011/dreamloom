import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/engine.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart';
import '../widgets/common.dart';
import 'home_controller.dart';
import 'resources.dart';
import '../../ui/widgets/txt.dart';

/// The engine's lesson ids (Lessons.all) and Luma's lines for them
/// (luma_lessons.dart). Most share the word; a few engine lessons point
/// at a broader UI lesson.
const engineToLesson = <String, String>{
  'well': 'well',
  'loom': 'loom',
  'post': 'post',
  'upgrades': 'upgrades',
  'well_keeper': 'keepers',
  'keeper_skill': 'keeper_skills',
  'works': 'loomworks',
  'carriers': 'carriers',
  'moments': 'map_moments',
  'lantern': 'lantern_workshop',
  'boulevard': 'boulevard',
  'market': 'market',
  'board': 'request_board',
  'missions': 'missions',
  'library': 'hill',
  'research': 'library',
  'edge': 'nightmare_edge',
  'gate': 'moon_gate',
  'dawn': 'dawn',
  'moon_tree': 'moon_tree',
  'cards': 'cards',
  'rare_dreams': 'rare_dreams',
  'events': 'events',
  'towns': 'towns',
  'shop': 'shop',
};

/// Luma's lesson for engine lesson [id]: the authored one, or (for the
/// few with none of their own) one built from the unlock's blurb.
Lesson lessonForEngine(String id) {
  final ui = lessons[engineToLesson[id]];
  if (ui != null) return ui;
  final def = Lessons.byId[id];
  final unlock = Unlocks.byId[id];
  final target = switch (id) {
    'loom_helper' => 'station:loom_0',
    'postmaster' => 'station:post',
    'commissions' => 'station:board',
    _ => 'none',
  };
  return Lesson(
    id: id,
    title: def?.title ?? unlock?.title ?? 'Luma says',
    target: target,
    lines: [
      LumaLine(
        unlock?.blurb ??
            switch (id) {
              'commissions' => 'A townsperson pinned a request on the Board. Fill it for stars!',
              _ => 'Something new is waiting in town. Take a look!',
            },
        LumaMood.happy,
      ),
    ],
  );
}

/// "Ask Luma": every lesson seen so far, to hear again.
class AskLumaSheet extends ConsumerWidget {
  const AskLumaSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const AskLumaSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final seen = LessonRules.replayable(g);
    final next = Engine.nextUnlock(g);
    return ListView(
      key: const Key('ask-luma'),
      shrinkWrap: true,
      children: [
        const SheetTitle('Ask Luma'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LumaPortrait(size: 56, mood: LumaMood.happy),
            const SizedBox(width: 10),
            Expanded(
              child: Txt(
                next == null
                    ? 'Everything in town is open. You are a dream legend!'
                    : tr('Next up: {0}. {1}.', [next.def.title, next.text]),
                key: const Key('ask-luma-next'),
                style: baloo(14, weight: 600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (seen.isEmpty)
          Txt(
            'Lessons you have heard show up here, to hear again.',
            style: baloo(14, color: Palette.textDim),
          ),
        for (final l in seen)
          ListTile(
            key: Key('ask-${l.id}'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.auto_awesome_rounded,
              color: Palette.moonGold,
            ),
            title: Txt(lessonForEngine(l.id).title, style: baloo(15)),
            trailing: const Icon(Icons.replay_rounded, color: Palette.textDim),
            onTap: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              ref.read(gameProvider.notifier).setTab(0);
              ref.read(lumaReplayProvider.notifier).ask(l.id);
            },
          ),
        const Divider(),
        const Glossary(),
      ],
    );
  }
}
