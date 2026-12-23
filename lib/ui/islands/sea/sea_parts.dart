import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/sleepsea.dart';
import '../../../game/model/sea_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';

/// Small pieces the Sleepsea's page, sheets and dives share.

const Color seaTeal = Color(0xFF3FD8CC);

/// A picture from the island set at a fixed width, standing on its bottom
/// edge (corals and divers stand on the sand).
class SeaPic extends StatelessWidget {
  const SeaPic(this.name, {super.key, required this.width});

  final String name;
  final double width;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.asset(
      IslandPic.asset(name),
      width: width,
      cacheWidth: (width * dpr).ceil().clamp(1, 800),
      fit: BoxFit.fitWidth,
      alignment: Alignment.bottomCenter,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox(width: width),
    );
  }
}

String pearlPic(int grade) => 'pearl_$grade';

/// "x12" next to a pearl's picture.
class PearlCount extends StatelessWidget {
  const PearlCount(this.grade, this.count, {super.key, this.size = 34});

  final int grade;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${tr(Sleepsea.pearls[grade].name)}: $count',
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IslandPic(pearlPic(grade), height: size),
        Txt('x$count', style: baloo(14, weight: 700).tabular),
      ],
    ),
  );
}

/// What a level of [u] does, in numbers: "60 s of air".
String seaEffect(SeaUpgrade u, int level) {
  String times(double v) => tr('x{0}', [v.toStringAsFixed(2)]);
  return switch (u) {
    SeaUpgrade.hull =>
      level < Sleepsea.layers.length
          ? tr('Down to {0}', [tr(Sleepsea.layers[level].name)])
          : tr('Deep Record {0}', [level - Sleepsea.layers.length + 1]),
    SeaUpgrade.air => tr('{0} s of air', [Sleepsea.airSeconds(level).round()]),
    SeaUpgrade.lamp => tr('Light {0}', [
      times(Sleepsea.sight(level) / Sleepsea.sight(0)),
    ]),
    SeaUpgrade.sonar => tr('Ping every {0} s', [
      Sleepsea.pingSeconds(level).toStringAsFixed(1),
    ]),
    SeaUpgrade.claw => tr('Grabs in {0} s', [
      Sleepsea.clawSeconds(level).toStringAsFixed(1),
    ]),
    SeaUpgrade.hold => tr('Room for {0} finds', [Sleepsea.holdSize(level)]),
    SeaUpgrade.berths => tr('{0} of 4 divers', [level]),
    SeaUpgrade.sorter => tr('{0}% second pearls', [
      (Sleepsea.sorterChance(level) * 100).round(),
    ]),
    SeaUpgrade.workshop =>
      level == 0
          ? 'Closed'
          : tr('Polishes up to {0}', [tr(Sleepsea.pearls[level].name)]),
    SeaUpgrade.plots => tr('Room for {0} pearls', [
      Sleepsea.plotsAt(level) * Sleepsea.pearlsPerPlot,
    ]),
    SeaUpgrade.pool => tr('Fills for {0} h', [
      Sleepsea.poolHours(level).round(),
    ]),
    SeaUpgrade.tender => level == 0 ? 'Not hired' : 'Gathers on its own',
  };
}

IconData seaIcon(SeaUpgrade u) => switch (u) {
  SeaUpgrade.hull => Icons.shield_rounded,
  SeaUpgrade.air => Icons.air_rounded,
  SeaUpgrade.lamp => Icons.light_mode_rounded,
  SeaUpgrade.sonar => Icons.radar_rounded,
  SeaUpgrade.claw => Icons.pan_tool_alt_rounded,
  SeaUpgrade.hold => Icons.inventory_2_rounded,
  SeaUpgrade.berths => Icons.hotel_rounded,
  SeaUpgrade.sorter => Icons.table_restaurant_rounded,
  SeaUpgrade.workshop => Icons.auto_fix_high_rounded,
  SeaUpgrade.plots => Icons.grid_view_rounded,
  SeaUpgrade.pool => Icons.waves_rounded,
  SeaUpgrade.tender => Icons.person_rounded,
};

/// One upgrade: what it does now, what the next level does, its price.
class SeaUpgradeRow extends ConsumerWidget {
  const SeaUpgradeRow(this.upgrade, {super.key});

  final SeaUpgrade upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final def = Sleepsea.upgrades[upgrade]!;
    final level = s.level(upgrade);
    final cost = SeaRules.cost(s, upgrade);
    final open = SeaRules.unlocked(s, upgrade);
    final now = tr(seaEffect(upgrade, level));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(seaIcon(upgrade), color: seaTeal, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  def.max == 1
                      ? tr(def.name)
                      : tr('{0} · Lv {1}', [tr(def.name), level]),
                  style: baloo(15, weight: 800, height: 1.15),
                ),
                Txt(
                  def.what,
                  style: baloo(14, color: Palette.textDim, height: 1.2),
                ),
                Txt(
                  cost == null
                      ? now
                      : '$now → ${tr(seaEffect(upgrade, level + 1))}',
                  style: baloo(14, weight: 700, color: seaTeal, height: 1.25),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BuyButton(
            key: Key('sea-buy-${upgrade.name}'),
            label: '',
            cost: cost,
            have: s.deepglow,
            icon: 'cur_deepglow',
            color: seaTeal,
            format: formatNumber,
            semanticLabel: def.name,
            lockedText: open
                ? null
                : tr('Reach {0}', [tr(Sleepsea.layers[def.needsLayer].name)]),
            onBuy: () => ref.read(gameProvider.notifier).buySea(upgrade),
          ),
        ],
      ),
    );
  }
}

/// How many upgrades of [place] can be paid for now.
int seaAffordable(SeaState s, SeaPlace place) => [
  for (final u in SeaUpgrade.values)
    if (Sleepsea.upgrades[u]!.place == place && SeaRules.canBuy(s, u)) u,
].length;

/// A heading inside a sheet.
class SeaHeading extends StatelessWidget {
  const SeaHeading(this.text, {super.key, this.help});

  final String text;

  /// The HowTo entry its "?" opens.
  final Widget? help;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 2),
    child: Row(
      children: [
        Expanded(child: Txt(text, style: baloo(17, weight: 800))),
        ?help,
      ],
    ),
  );
}
