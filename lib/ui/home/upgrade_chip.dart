import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import '../shop/short_sheet.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/hold_buy.dart';
import '../widgets/txt.dart';
import '../world/world_camera.dart';
import 'calm.dart';
import 'station_cards.dart';
import 'station_pictures.dart';

/// What a building's chip sells now (2.0): its helper once affordable,
/// else its next step.
class ChipOffer {
  const ChipOffer.hire(this.cost) : step = null;
  ChipOffer.up(StepUp this.step) : cost = step.cost;

  final StepUp? step;
  final double cost;

  bool get hires => step == null;

  static const flow = {
    StationId.well,
    StationId.looms,
    StationId.post,
    StationId.works,
  };

  /// Whether someone could start at [r], were there the light.
  static bool hirable(GameState g, StationRef r) => r.station == StationId.looms
      ? g.looms[r.loom].owned &&
            !g.looms[r.loom].hasHelper &&
            UnlockRules.isOpen(g, 'loom_helper')
      : StationRules.keeperAvailable(g, r.station);

  /// The cheapest first helper: where the hiring lesson happens.
  static StationRef? firstHire(GameState g) {
    StationRef? best;
    var least = double.infinity;
    for (final r in const [
      StationRef.loom(0),
      StationRef(StationId.well),
      StationRef(StationId.post),
    ]) {
      if (!hirable(g, r)) continue;
      final cost = r.station == StationId.looms
          ? Economy.helperCostFor(g, r.loom)
          : StationRules.keeperCost(g, r.station) ?? double.infinity;
      if (cost < least) {
        least = cost;
        best = r;
      }
    }
    return best;
  }

  /// Null: nothing to buy here now (not built, being built, all bought).
  static ChipOffer? of(GameState g, StationRef r, DateTime now) {
    if (!flow.contains(r.station)) return null;
    final looms = r.station == StationId.looms;
    if (looms && (r.loom >= g.looms.length || !g.looms[r.loom].owned)) {
      return null;
    }
    if (GrowthRules.jobAt(g, r.spriteId) != null) return null;
    // While Luma teaches hiring, the light is saved for that (2.0).
    final saving = g.tutorialStep == GameState.tutorialHire;
    if (saving
        ? hirable(g, r)
        : looms
        ? Engine.canHire(g, r.loom)
        : StationRules.canHireKeeper(g, r.station)) {
      return ChipOffer.hire(
        looms
            ? Economy.helperCostFor(g, r.loom)
            : StationRules.keeperCost(g, r.station) ?? 0,
      );
    }
    if (saving) return null;
    final step = StepUps.next(g, r.station, now, loom: r.loom);
    return step == null ? null : ChipOffer.up(step);
  }
}

/// A chip on the map: whose, over which point, and what it sells.
typedef TownChip = ({
  StationRef at,
  WorldPoint pos,
  ChipOffer offer,
  bool hand,
});

/// The price tag under a building: a tap buys, a held finger goes on
/// buying, and "…" opens the whole card.
class UpgradeChip extends ConsumerWidget {
  const UpgradeChip({
    super.key,
    required this.at,
    required this.offer,
    required this.hand,
    required this.onOpen,
    required this.open,
    this.buyKey,
  });

  /// With its "…", for the building tapped last.
  final bool open;

  /// Where Luma's finger points.
  final GlobalKey? buyKey;

  final StationRef at;
  final ChipOffer offer;

  /// A hand points at it: the one to buy now.
  final bool hand;
  final VoidCallback onOpen;

  static const Size size = Size(168, 52);

  /// Not the one tapped last: only its price, so the town stays in view.
  static const Size slim = Size(122, 50);

  static const _ink = Color(0xFF3B2D80);
  static const _go = Color(0xFF2E9E62);

  /// Buys once at [r]. Used by the chip and by the card's button.
  static Bought buy(
    GameController c,
    StationRef r, {
    BuyMode mode = BuyMode.x1,
  }) {
    int stars() => StepUps.stars(c.game, r.station, loom: r.loom);
    final before = stars();
    if (!c.stepUp(r.station, loom: r.loom, mode: mode)) return Bought.nothing;
    return stars() > before ? Bought.star : Bought.one;
  }

  Bought _buy(BuildContext context, WidgetRef ref, {required bool held}) {
    final c = ref.read(gameProvider.notifier);
    final g = c.game;
    final now = ChipOffer.of(g, at, c.now);
    if (now == null) return Bought.nothing;
    if (now.cost > g.dreamlight) {
      if (held) return Bought.nothing;
      c.tick();
      if (Calm.learning(g)) {
        onOpen();
      } else {
        unawaited(
          ShortSheet.open(
            context,
            cost: now.cost,
            gems: false,
            what: tr(now.hires ? 'Hire' : 'Upgrade'),
            // What was paid for, even if a helper can be hired by now too.
            onBuy: () =>
                now.hires ? _buy(context, ref, held: false) : buy(c, at),
          ),
        );
      }
      return Bought.nothing;
    }
    if (now.hires) {
      // Someone new is never hired by a finger that was only buying on.
      if (held) return Bought.nothing;
      at.station == StationId.looms
          ? c.hireHelper(at.loom)
          : c.hireKeeper(at.station);
      return Bought.one;
    }
    return buy(c, at);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final can = offer.cost <= g.dreamlight;
    final (share, _) = StepUps.star(g, at.station, loom: at.loom);
    final what = tr(offer.hires ? 'Hire' : 'Upgrade');
    final price = Economy.format(offer.cost, g);
    final name = tr(stationName(g, at));
    final go = can ? _go : const Color(0xFF8A84A8);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xF2FFF8EE),
                borderRadius: BorderRadius.circular(18),
                border: can ? Border.all(color: _go, width: 2.5) : null,
                boxShadow: const [
                  BoxShadow(color: Color(0x55000010), blurRadius: 8),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    key: buyKey,
                    child: HoldBuy(
                      onBuy: (held) => _buy(context, ref, held: held),
                      builder: (context, tap) => Semantics(
                        button: true,
                        label: '$name: $what, $price',
                        excludeSemantics: true,
                        onTap: tap,
                        child: Bounce(
                          key: Key('chip-buy-${at.spriteId}'),
                          quiet: true,
                          onTap: tap,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(6, 3, open ? 0 : 6, 5),
                            child: Column(
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      children: [
                                        // Whose price it is: the building
                                        // itself, with what it gets.
                                        SizedBox(
                                          width: 42,
                                          height: 36,
                                          child: Stack(
                                            children: [
                                              IslandPic(
                                                stationPicture(g, at),
                                                height: 36,
                                              ),
                                              Positioned(
                                                right: 0,
                                                bottom: 0,
                                                child: DecoratedBox(
                                                  decoration:
                                                      const BoxDecoration(
                                                        color: Colors.white,
                                                        shape: BoxShape.circle,
                                                      ),
                                                  child: Icon(
                                                    offer.hires
                                                        ? Icons
                                                              .account_circle_rounded
                                                        : Icons
                                                              .arrow_circle_up_rounded,
                                                    size: 22,
                                                    color: go,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const GameIcon(
                                          'cur_dreamlight',
                                          size: 18,
                                        ),
                                        const SizedBox(width: 2),
                                        Txt(
                                          price,
                                          style: baloo(
                                            18,
                                            weight: 800,
                                            color: _ink,
                                          ).tabular,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (!offer.hires || !can)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: SoftBar(
                                      // Towards someone new: the light.
                                      value: offer.hires
                                          ? (g.dreamlight / offer.cost).clamp(
                                              0.0,
                                              1.0,
                                            )
                                          : share,
                                      height: 6,
                                      color: const Color(0xFFE79A1C),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (open)
                    Semantics(
                      button: true,
                      label: tr('More about {0}', [name]),
                      excludeSemantics: true,
                      onTap: onOpen,
                      child: Bounce(
                        key: Key('chip-more-${at.spriteId}'),
                        onTap: onOpen,
                        child: const SizedBox(
                          width: 48,
                          height: 52,
                          child: Icon(Icons.more_horiz_rounded, color: _ink),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (hand) const Positioned(left: 40, top: 26, child: PointingHand()),
        ],
      ),
    );
  }
}

/// A hand tapping: "this one".
class PointingHand extends StatefulWidget {
  const PointingHand({super.key});

  @override
  State<PointingHand> createState() => _PointingHandState();
}

class _PointingHandState extends State<PointingHand>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    still ? _c.stop() : unawaited(_c.repeat());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 5 * math.sin(_c.value * 2 * math.pi)),
        child: child,
      ),
      child: const Icon(
        Icons.touch_app_rounded,
        size: 34,
        color: Colors.white,
        shadows: [Shadow(color: Color(0xFF2A1F4E), blurRadius: 5)],
      ),
    ),
  );
}
