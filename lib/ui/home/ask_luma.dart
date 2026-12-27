import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/engine.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import 'home_controller.dart';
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
  'town_level': 'town_level',
  'builders': 'builders',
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
              'commissions' => 'A townsperson pinned a request on the Board. Fill it for gems!',
              _ => 'Something new is waiting in town. Take a look!',
            },
        LumaMood.happy,
      ),
    ],
  );
}

/// The picture of an engine lesson.
String lessonPicture(String id) => switch (id) {
  'well' => 'showpieces/moon_well_t2',
  'loom' || 'loom_helper' => 'showpieces/loom_workshop_t2',
  'post' => 'showpieces/dream_post_t2',
  'postmaster' => 'portraits/portrait_postmaster_l1',
  'upgrades' => 'menu_upgrade',
  'well_keeper' => 'portraits/portrait_wellkeeper_l1',
  'keeper_skill' => 'menu_boost',
  'works' => 'loomworks/loomworks_hall_2',
  'carriers' => 'folk/villager_mint_idle',
  'moments' => 'moments/moment_falling_star',
  'lantern' => 'village/village_workshop_t3',
  'boulevard' => 'boulevard/parade_float_moon',
  'market' => 'market/market_stall_2',
  'board' || 'commissions' => 'market/request_board',
  'missions' => 'menu_missions',
  'library' => 'hill/observatory_open',
  'research' => 'hill/telescope',
  'edge' => 'edge/watchtower_2',
  'gate' => 'showpieces/moon_gate_2',
  'town_level' => 'menu_rank',
  'builders' => 'showpieces/prop_scaffold',
  'moon_tree' => 'menu_tree',
  'cards' => 'menu_cards',
  'rare_dreams' => 'menu_rare',
  'events' => 'menu_gift',
  'towns' => 'harbour/harbour_lighthouse',
  'shop' => 'menu_shop',
  _ => 'luma/luma_happy',
};

/// "Ask Luma": every lesson seen so far, to hear again.
class AskLumaSheet extends ConsumerWidget {
  const AskLumaSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const AskLumaSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final seen = LessonRules.replayable(g, ref.read(gameProvider.notifier).now);
    final next = Engine.nextUnlock(g);
    // The one thing to do now, in the words of the mission on top of the
    // map (1.8): she used to name another one here.
    final goal = GoalRules.current(g);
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
                goal != null
                    ? goal.done
                          ? 'Mission done! Tap the gold card on the map.'
                          : tr('Do this now: {0}', [tr(goal.def.text)])
                    : next == null
                    ? 'Everything in town is open. You are a dream legend!'
                    : tr('Next up: {0}. {1}.', [next.def.title, next.text]),
                key: const Key('ask-luma-next'),
                style: baloo(14, weight: 600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // What the town dreams tonight: only for the fun of it.
        Txt(
          Engine.murmur(g, ref.read(gameProvider.notifier).now),
          key: const Key('luma-murmur'),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 10),
        if (seen.isEmpty)
          Txt(
            'Lessons you have heard show up here, to hear again.',
            style: baloo(14, color: Palette.textDim),
          ),
        TileGrid(
          tile: 100,
          children: [
            for (final l in seen)
              PicTile(
                tapKey: Key('ask-${l.id}'),
                onTap: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  ref.read(gameProvider.notifier).setTab(0);
                  ref.read(lumaReplayProvider.notifier).ask(l.id);
                },
                picture: IslandPic(lessonPicture(l.id), height: 58),
                height: 60,
                accent: const Color(0xFFB98CFF),
                name: lessonForEngine(l.id).title,
              ),
          ],
        ),
      ],
    );
  }
}
