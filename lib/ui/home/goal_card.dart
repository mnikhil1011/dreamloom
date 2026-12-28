import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/goals.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/bounce.dart';
import '../widgets/txt.dart';
import 'chapter_page.dart';
import 'go_to.dart';
import 'home_controller.dart';
import 'station_cards.dart';
import '../build/builder_look.dart' show buildingPicture;
import 'station_pictures.dart';
import 'town_map.dart';

/// The mission, always on the town (1.8): a picture, a few words, a bar
/// and the reward. A tap goes there; once done, a tap takes the reward
/// and the next mission slides in.
class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.home, required this.goal});

  final HomeController home;
  final GoalView goal;

  /// A narrow phone, or large text on a common one: no moons, a smaller
  /// picture and reward, so that the words keep the room.
  static bool slim(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w < 350 ||
        (w < 400 && MediaQuery.textScalerOf(context).scale(10) > 11.5);
  }

  /// Takes the reward of [goal], which is done; it flies up from the middle
  /// of [context]'s box.
  static void take(BuildContext context, WidgetRef ref, GoalView goal) {
    final overlay = Navigator.of(context, rootNavigator: true).context;
    final box = context.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(box.size.center(Offset.zero));
    if (!ref.read(gameProvider.notifier).claimGoal() || !overlay.mounted) {
      return;
    }
    flyToCounter(overlay, icon: 'cur_dreamlight', from: from);
    if (goal.def.stars > 0) {
      flyToCounter(overlay, icon: 'cur_star', from: from);
    }
    if (goal.small) return;
    final from0 = Goals.chapterOf(goal.number);
    if (Goals.chapterOf(goal.number + 1) != from0) {
      unawaited(ChapterPage.open(overlay, from0));
    }
  }

  static String picture(GameState g, GoalDef d) => switch (d.kind) {
    GoalKind.loom => stationPicture(g, StationRef.loom(d.index)),
    // About someone: them, not their building (1.8).
    GoalKind.helper || GoalKind.cheer => 'folk/villager_mint_idle',
    GoalKind.station => stationPicture(
      g,
      StationRef(d.station ?? StationId.well),
    ),
    GoalKind.keeper => keeperPicture(d.station!, 1),
    GoalKind.venue =>
      'venues/${TownMap.venueSprite(VenueRules.face(g, Venues.byId[d.id]!), 1, null)}',
    GoalKind.treat => 'props/${Venues.byId[d.id]!.icon}',
    GoalKind.shows =>
      'props/${VenueRules.face(g, Venues.theater).shows.first.icon}',
    GoalKind.machine => stationPicture(g, const StationRef(StationId.works)),
    GoalKind.drops => 'props/drop_star_0',
    GoalKind.lantern => stationPicture(g, const StationRef(StationId.lantern)),
    GoalKind.unlock => 'menu_next',
    GoalKind.town => 'menu_rank',
    GoalKind.build => buildingPicture(g, d.id!),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final done = goal.done;
    final reward = Economy.format(GoalRules.reward(g, c.now), g);
    final many = goal.need > 1 && goal.def.kind != GoalKind.unlock;
    // Something to buy: how much of its price is in hand.
    final price = done || many || goal.small ? null : GoalRules.cost(g);
    final fraction = price == null
        ? goal.fraction
        : (g.dreamlight / price).clamp(0.0, 1.0);
    final count = many
        ? '${formatCount(goal.have.clamp(0, goal.need).floor())}/'
              '${formatCount(goal.need.round())}'
        : price != null
        ? '${Economy.format(g.dreamlight.clamp(0, price).toDouble(), g)}/'
              '${Economy.format(price, g)}'
        : null;
    // A wait says how long, not two big numbers (1.8).
    final wait = done || many || goal.small || goal.def.kind == GoalKind.unlock
        ? null
        : GoalRules.waitSeconds(g, c.now);
    final soon = wait != null && wait >= 60 && wait < 24 * 3600
        ? tr('in {0}', [
            wait < 3600
                ? tr('{0} min', [(wait / 60).ceil()])
                : tr('{0} h', [(wait / 3600).ceil()]),
          ])
        : count;
    final still = MediaQuery.disableAnimationsOf(context);
    final slim = GoalCard.slim(context);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: still ? 0 : 350),
      transitionBuilder: (child, a) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.5),
          end: Offset.zero,
        ).animate(a),
        child: FadeTransition(opacity: a, child: child),
      ),
      child: Semantics(
        key: ValueKey((goal.number, goal.small)),
        button: true,
        label: trn(
          [
            tr('Mission: {0}', [tr(goal.def.text)]),
            if (done) tr('Done! Tap to collect'),
            ?soon,
            if (goal.gift) tr('Reward: {0} dreamlight', [reward]),
          ].join(', '),
        ),
        excludeSemantics: true,
        child: Bounce(
          key: const Key('goal-card'),
          onTap: done
              ? () => take(context, ref, goal)
              : () => home.worldHomeKey.currentState?.showGoal(goal),
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: done
                    ? const [Color(0xFFFFE08A), Color(0xFFF6C75A)]
                    : const [Color(0xF25A46AE), Color(0xF22F2468)],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Palette.moonGold.withValues(alpha: done ? 1 : 0.7),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: done
                      ? const Color(0x99F6C75A)
                      : const Color(0x66000010),
                  blurRadius: done ? 18 : 10,
                ),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: slim ? 38 : 48,
                  child: IslandPic(
                    picture(g, goal.def),
                    height: slim ? 36 : 44,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Done is said first: the gold card still read
                      // "Upgrade the loom" (QA on 1.8).
                      if (done)
                        Txt(
                          'Done! Tap to collect',
                          key: const Key('goal-done'),
                          style: baloo(
                            16,
                            weight: 800,
                            height: 1.12,
                            color: const Color(0xFF3A2A12),
                          ),
                        ),
                      Txt(
                        goal.def.text,
                        key: const Key('goal-text'),
                        style: baloo(
                          done ? 14 : 15,
                          weight: done ? 600 : 800,
                          height: 1.12,
                          color: done ? const Color(0xFF5C4520) : Palette.text,
                        ),
                      ),
                      if (!done && (soon != null || goal.fraction > 0)) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: SoftBar(value: fraction, height: 8),
                            ),
                            if (soon != null) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Txt(
                                    soon,
                                    key: const Key('goal-count'),
                                    style: baloo(14, weight: 700),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (done)
                  Container(
                    key: const Key('goal-take'),
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A2A12),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: _Reward(text: reward, stars: goal.def.stars),
                  )
                else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const GoPill(key: Key('goal-go')),
                      if (goal.gift && !slim)
                        _Reward(text: reward, stars: goal.def.stars),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Reward extends StatelessWidget {
  const _Reward({required this.text, required this.stars});

  final String text;
  final int stars;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 88),
    child: FittedBox(fit: BoxFit.scaleDown, child: _rows()),
  );

  Widget _rows() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GameIcon('cur_dreamlight', size: 18),
          const SizedBox(width: 3),
          Txt('+$text', style: baloo(15, weight: 800, color: Palette.moonGold)),
        ],
      ),
      if (stars > 0)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GameIcon('cur_star', size: 16),
            const SizedBox(width: 3),
            Txt('+$stars', style: baloo(14, weight: 800)),
          ],
        ),
    ],
  );
}
