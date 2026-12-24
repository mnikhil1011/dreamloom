import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/dawn_ranks.dart';
import '../../config/islands.dart';
import '../../config/night_pass.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/launch.dart';
import '../../game/model/game_state.dart';
import '../home/building_album.dart';
import '../home/hud.dart' show nextUnlockText;
import '../home/station_cards.dart';
import '../home/station_pictures.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

/// Something the player can look forward to.
class NextThing {
  const NextThing({
    required this.id,
    required this.picture,
    required this.title,
    required this.line,
    required this.value,
    this.misty = true,
    this.color = Palette.moonGold,
  });

  final String id;
  final String picture;
  final String title;
  final String line;

  /// How near it is, 0 to 1.
  final double value;

  /// Only its shape shows.
  final bool misty;
  final Color color;
}

/// What comes next (1.6 launch): places, looks, events and prizes, each
/// with the day or the deed that brings it.
abstract final class WhatsNext {
  static List<NextThing> of(GameState g, DateTime now) => [
    ?_unlock(g, now),
    ?_look(g),
    ..._islands(g, now),
    ?_town(g, now),
    ?_pass(g),
    ?_festival(g, now),
    ?_rank(g),
  ];

  static NextThing? _unlock(GameState g, DateTime now) {
    final next = Engine.nextUnlock(g);
    if (next == null) return null;
    final station = next.def.station;
    return NextThing(
      id: 'unlock',
      picture: station != null
          ? stationPicture(g, StationRef(station))
          : switch (next.def.id) {
              'board' => 'market/request_board',
              'well_keeper' => keeperPicture(StationId.well, 1),
              'postmaster' => keeperPicture(StationId.post, 1),
              _ => 'menu_face',
            },
      title: next.def.title,
      line: _after(nextUnlockText(g, next, now)),
      value: next.fraction,
    );
  }

  /// "Loomworks: need 8K" under its own name says only "Need 8K".
  static String _after(String text) {
    final at = text.indexOf(': ');
    if (at < 0) return text;
    final rest = text.substring(at + 2);
    return rest.isEmpty ? text : rest[0].toUpperCase() + rest.substring(1);
  }

  /// The building closest to a new look.
  static NextThing? _look(GameState g) {
    if (g.tutorialStep < GameState.tutorialDone) return null;
    NextThing? best;
    for (final id in Tiers.doubles.keys) {
      final level = id == StationId.looms
          ? g.looms.first.level
          : id == StationId.works
          ? BuildingAlbum.worksLevel(g)
          : g.station(id).level;
      final next = Tiers.nextLevel(level);
      if (level < 1 || next == null) continue;
      final value = level / next;
      if (best != null && best.value >= value) continue;
      best = NextThing(
        id: 'look',
        picture: lookPicture(g, id, next),
        title: tr('{0}: a new look', [tr(stationName(g, StationRef(id)))]),
        line: tr('Level {0} of {1}', [level, next]),
        value: value,
      );
    }
    return best;
  }

  static Iterable<NextThing> _islands(GameState g, DateTime now) sync* {
    final day = IslandRules.day(g, now);
    var seen = 0;
    for (final def in Islands.all) {
      final stage = IslandRules.stage(g, def.id, now);
      if (stage == IslandStage.open) continue;
      if (!def.built || seen == 2) return;
      seen++;
      final ready = stage == IslandStage.ready;
      final met = IslandRules.needsMet(g, def.id);
      yield NextThing(
        id: 'island-${def.id.name}',
        picture: IslandPic.mapName(def.id),
        // Its name stays in the mist until its teaser shows.
        title: stage == IslandStage.hidden
            ? 'Somewhere past the mist…'
            : def.name,
        line: ready
            ? 'Ready for a first visit!'
            : day >= def.openDay
            ? def.needs
            : met
            ? tr('Opens on day {0}', [def.openDay])
            : tr('From day {0}. {1}', [def.openDay, tr(def.needs)]),
        value: ready
            ? 1
            : (day / def.openDay).clamp(0.0, 1.0) * (met ? 1 : 0.8),
        misty: !ready,
        color: Color(def.color),
      );
    }
  }

  static NextThing? _town(GameState g, DateTime now) {
    final open = Engine.unlockedTowns(g);
    for (var i = 0; i < Towns.all.length; i++) {
      if (open.contains(i)) continue;
      final t = Towns.all[i];
      final dawns = TownRules.unlockDawns(g, i);
      return NextThing(
        id: 'town',
        picture: townPicture(t.twist),
        title: t.name,
        // The Dawns first, then the days.
        line: g.dawnCount < dawns
            ? tr('Dawn {0} of {1}', [g.dawnCount, dawns])
            : tr('Opens on day {0}', [t.unlockDays + 1]),
        value: math
            .min(
              dawns == 0 ? 1.0 : g.dawnCount / dawns,
              t.unlockDays == 0
                  ? 1.0
                  : (IslandRules.day(g, now) - 1) / t.unlockDays,
            )
            .clamp(0.0, 1.0),
      );
    }
    return null;
  }

  static NextThing? _pass(GameState g) {
    final p = g.launch.pass;
    final reached = PassRules.reached(p);
    if (!p.bought || p.season == 0 || reached >= NightPass.steps) return null;
    return NextThing(
      id: 'pass',
      picture: 'menu_pass',
      title: 'Night Pass',
      line: tr('{0} / {1} to step {2}', [
        p.points - reached * NightPass.stepPoints,
        NightPass.stepPoints,
        reached + 1,
      ]),
      value: (p.points % NightPass.stepPoints) / NightPass.stepPoints,
      misty: false,
    );
  }

  static NextThing? _festival(GameState g, DateTime now) {
    if (g.tutorialStep < GameState.tutorialDone) return null;
    final e = Engine.activeEvent(now, g);
    if (e != null) {
      return NextThing(
        id: 'festival',
        picture: e.keepsakeAt > 0
            ? 'opening_lantern'
            : 'moments/moment_falling_star',
        title: e.name,
        line: tr('Now! Ends in {0}', [
          formatLongDuration(EventRules.timeLeft(now, g)),
        ]),
        value: 1,
        misty: false,
        color: Color(e.color),
      );
    }
    final next = EventRules.upcoming(now);
    if (next == null) return null;
    final wait = Duration(
      milliseconds: next.startMs - now.millisecondsSinceEpoch,
    );
    if (wait > const Duration(days: 14)) return null;
    return NextThing(
      id: 'festival',
      picture: 'moments/moment_falling_star',
      title: next.name,
      line: tr('In {0}', [formatLongDuration(wait)]),
      value: 1 - wait.inMinutes / const Duration(days: 14).inMinutes,
      color: Color(next.color),
    );
  }

  static NextThing? _rank(GameState g) {
    if (g.dawnCount == 0) return null;
    final at = DawnRanks.nextAt(g.dawnCount);
    final rank = DawnRanks.rank(g.dawnCount) + 1;
    return NextThing(
      id: 'rank',
      picture: 'menu_rank',
      title: DawnRanks.name(rank),
      line: tr('Dawn {0} of {1}', [g.dawnCount, at]),
      value: (g.dawnCount % DawnRanks.every) / DawnRanks.every,
      misty: false,
    );
  }
}

class WhatsNextSheet extends ConsumerWidget {
  const WhatsNextSheet({super.key});

  static Future<void> open(BuildContext context, WidgetRef ref) {
    ref.read(gameProvider.notifier).logJournal('next');
    return showGameSheet<void>(context, (_) => const WhatsNextSheet());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final things = WhatsNext.of(g, ref.read(gameProvider.notifier).now);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle(
          'What’s next',
          picture: IslandPic('menu_next', height: 64),
        ),
        Flexible(
          child: ListView(
            key: const Key('next-sheet'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, top: 6),
            children: [
              TileGrid(
                tile: 145,
                children: [
                  for (final t in things)
                    PicTile(
                      key: Key('next-${t.id}'),
                      picture: IslandPic(
                        t.picture,
                        height: 84,
                        silhouette: t.misty,
                        mist: Color.lerp(t.color, Palette.skyTop, 0.35),
                      ),
                      height: 84,
                      name: t.title,
                      line: t.line,
                      accent: t.color,
                      lit: t.value >= 1,
                      extra: [
                        const SizedBox(height: 6),
                        SoftBar(value: t.value.clamp(0, 1), color: t.color),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Txt(
                'And past that? More mist, and more islands in it.',
                textAlign: TextAlign.center,
                style: baloo(14, color: Palette.textDim),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}
