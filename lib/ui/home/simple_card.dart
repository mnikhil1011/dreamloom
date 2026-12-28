import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import '../world/crew.dart';
import 'station_cards.dart';
import 'station_pictures.dart';

/// Whether the cards show every number and button ("More"), kept while
/// the game is open.
class CardMore extends Notifier<bool> {
  CardMore([this._start = false]);

  final bool _start;

  @override
  bool build() => _start;

  void set({required bool on}) => state = on;
}

final cardMoreProvider = NotifierProvider<CardMore, bool>(CardMore.new);

/// The card of a building the dreams pass through (1.8): pictures for what
/// goes in and comes out, one Upgrade button that says what it changes, how
/// far the next doubling is, and who works there. Nothing to compare.
class SimpleCard extends ConsumerWidget {
  const SimpleCard({
    super.key,
    required this.station,
    this.loom = 0,
    this.busy = false,
  });

  final StationId station;
  final int loom;

  /// Builders are making its new look: only who works there (or could be
  /// hired) shows, as nothing else can be bought until they are done.
  final bool busy;

  static (String?, String) goods(StationId id) => switch (id) {
    StationId.well => (null, Goods.moon),
    StationId.looms => (Goods.moon, Goods.dream),
    StationId.works => (Goods.dream, Goods.jar),
    _ => (Goods.dream, Goods.light),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final (from, to) = goods(station);
    final looms = station == StationId.looms;
    final step = StepUps.next(g, station, c.now, loom: loom);
    final makes = StepUps.makes(g, station, loom, c.now);
    final (share, starAt) = StepUps.star(g, station, loom: loom);
    final works = looms ? g.looms[loom].hasHelper : g.station(station).keeper;
    final level = looms ? g.looms[loom].level : g.station(station).level;
    // The next level is a new look: a builder makes it.
    final newLook =
        station != StationId.works &&
        step?.kind == StepKind.level &&
        Economy.lookNext(level);
    final hiring =
        !works &&
        (looms
            ? UnlockRules.isOpen(g, 'loom_helper')
            : StationRules.keeperAvailable(g, station));
    final name = looms
        ? Engine.loomDef(g, loom).helperName
        : Stations.keeperName[station] ?? '';
    final portrait = looms
        ? 'folk/villager_mint_idle'
        : keeperPicture(station, g.station(station).keeperLevel);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!busy) ...[
          Row(
            key: const Key('card-goods'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (from != null) ...[
                IslandPic('props/$from', height: 46),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: Palette.moonGold,
                    size: 26,
                  ),
                ),
              ],
              IslandPic('props/$to', height: 46),
              const SizedBox(width: 8),
              Flexible(
                child: Txt(
                  station == StationId.works
                      ? tr('Dreams pay {0}', ['x${makes.toStringAsFixed(2)}'])
                      : '${formatRate(makes)}/s',
                  key: const Key('card-makes'),
                  style: baloo(19, weight: 800).tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (starAt != null) ...[
            Semantics(
              label: tr('Twice as much at level {0}', [starAt]),
              excludeSemantics: true,
              child: Row(
                children: [
                  Expanded(child: SoftBar(value: share, height: 12)),
                  const SizedBox(width: 6),
                  const Icon(Icons.star_rounded, color: Palette.moonGold),
                  Txt(
                    'x2',
                    style: baloo(16, weight: 800, color: Palette.moonGold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (step == null)
            Txt(
              'Fully upgraded!',
              style: baloo(16, weight: 800, color: Palette.moonGold),
            )
          else
            GuideTarget(
              kind: 'upgrade',
              child: _BigUpgrade(
                key: const Key('card-up-x1'),
                step: step,
                look: newLook
                    ? Duration(
                        seconds: GrowthRules.lookSeconds(
                          g,
                          station == StationId.looms
                              ? Roster.loomId(loom)
                              : station.name,
                        ).ceil(),
                      )
                    : null,
                busy: newLook && !GrowthRules.canStartLook(g),
                have: g.dreamlight,
                format: (v) => Economy.format(v, g),
                onStep: () => c.stepUp(station, loom: loom),
              ),
            ),
        ],
        if (works || hiring) const SizedBox(height: 10),
        if (works)
          Row(
            key: const Key('card-worker'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IslandPic(portrait, height: 36),
              const SizedBox(width: 8),
              Flexible(
                child: Txt(
                  tr('{0} works here', [name]),
                  style: baloo(15, weight: 700),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF8FE3B0),
                size: 20,
              ),
            ],
          )
        else if (hiring)
          Row(
            children: [
              IslandPic(portrait, height: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(name, style: baloo(16, weight: 800)),
                    Txt(
                      Stations.keeperWork[station] ?? 'Works without your taps',
                      key: const Key('card-work'),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GuideTarget(
                kind: 'hire',
                child: BuyButton(
                  key: const Key('card-hire'),
                  label: 'Hire',
                  semanticLabel: tr('Hire {0}', [name]),
                  cost: looms
                      ? Economy.helperCostFor(g, loom)
                      : StationRules.keeperCost(g, station) ?? 0,
                  have: g.dreamlight,
                  format: (v) => Economy.format(v, g),
                  onBuy: () =>
                      looms ? c.hireHelper(loom) : c.hireKeeper(station),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The one button: what it does, from what to what, and the price. Held
/// down it goes on buying, so nobody has to tap fast.
class _BigUpgrade extends StatefulWidget {
  const _BigUpgrade({
    super.key,
    required this.step,
    this.look,
    this.busy = false,
    required this.have,
    required this.format,
    required this.onStep,
  });

  final StepUp step;

  /// It brings a new look, which takes a builder so long.
  final Duration? look;

  /// No builder is free for it.
  final bool busy;
  final double have;
  final String Function(double) format;
  final bool Function() onStep;

  @override
  State<_BigUpgrade> createState() => _BigUpgradeState();
}

class _BigUpgradeState extends State<_BigUpgrade> {
  Timer? _hold;
  bool _held = false;

  void _down() {
    _held = false;
    _hold?.cancel();
    _hold = Timer(const Duration(milliseconds: 450), () {
      _held = true;
      _hold = Timer.periodic(const Duration(milliseconds: 150), (_) {
        if (!mounted || !widget.onStep()) _hold?.cancel();
      });
    });
  }

  void _up() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  static String _what(StepUp s) => switch (s.kind) {
    StepKind.level => tr('Upgrade'),
    StepKind.train => tr('Train {0}', [
      tr(Stations.keeperName[s.station] ?? ''),
    ]),
    StepKind.carrier => tr('One more carrier'),
    StepKind.slippers => tr('Faster carriers'),
    StepKind.polisher => tr('Shinier dreams'),
    StepKind.bottler => tr('Bigger bottles'),
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.step;
    final poor = s.cost > widget.have;
    final short = poor || widget.busy;
    final look = widget.look;
    final what = look == null ? _what(s) : tr('A new look!');
    final ink = short ? Palette.text : Palette.skyTop;
    final change = s.station == StationId.works
        ? tr('Dreams pay {0}', [
            'x${s.before.toStringAsFixed(2)} → x${s.after.toStringAsFixed(2)}',
          ])
        : '${formatRate(s.before)}/s → ${formatRate(s.after)}/s';
    final price = poor
        ? tr('Need {0} more', [
            widget.format((s.cost - widget.have).ceilToDouble()),
          ])
        : widget.format(s.cost);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (_) => _down(),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: PopButton(
            minWidth: 260,
            maxWidth: 320,
            semanticLabel: '$what, $change, $price',
            onPressed: short
                ? null
                : () {
                    if (!_held) widget.onStep();
                  },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Txt(what, style: baloo(17, weight: 800, color: ink)),
                if (look != null && look > Duration.zero)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 16, color: ink),
                      const SizedBox(width: 4),
                      Txt(
                        formatDuration(look),
                        key: const Key('card-look-time'),
                        style: baloo(14, weight: 700, color: ink),
                      ),
                    ],
                  ),
                Txt(
                  change,
                  key: const Key('card-change'),
                  style: baloo(15, weight: 700, color: ink).tabular,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GameIcon('cur_dreamlight', size: 18),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Txt(
                        price,
                        style: baloo(16, weight: 800, color: ink),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (widget.busy) ...[
          const SizedBox(height: 4),
          Txt(
            'The builders are busy',
            key: const Key('card-busy'),
            style: baloo(14, weight: 700, color: Palette.textDim),
          ),
        ] else if (poor) ...[
          const SizedBox(height: 4),
          SizedBox(
            width: 220,
            child: SoftBar(
              value: (widget.have / s.cost).clamp(0.0, 1.0),
              height: 6,
            ),
          ),
        ],
      ],
    );
  }
}
