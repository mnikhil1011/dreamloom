import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../config/islands.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../../game/model/dunes_state.dart';
import '../../../game/model/game_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';

/// Small pieces the Dunes' page and sheets share.

const Color duneGold = Color(0xFFF2B95A);
const Color duneViolet = Color(0xFFB7A2F0);

String goodPic(Good g) => 'good_${g.index}';
String oasisPic(int o) => 'oasis_${Dunes.oases[o].good.index}';

String percent(double part) => '${(part * 100).round()}%';

/// "+1.2K glimmer sand, 4 sleep sand": what a load is worth.
String loadWords(DuneLoad l) => [
  if (l.sand >= 1 || l.sleep == 0)
    tr('{0} glimmer sand', [formatNumber(l.sand)]),
  if (l.sleep > 0) tr('{0} sleep sand', [formatCount(l.sleep)]),
].join(' · ');

/// What a level of [u] does, in numbers.
String duneEffect(DuneUpgrade u, int level) => switch (u) {
  DuneUpgrade.caravans => tr('{0} caravans', [Dunes.caravansAt(level)]),
  DuneUpgrade.masters => tr('{0} of {1} masters', [
    level,
    Dunes.masters.length,
  ]),
  DuneUpgrade.saddles => tr('x{0}', [formatRate(Dunes.saddlesAt(level))]),
  DuneUpgrade.wells => tr('{0} less time', [percent(1 - Dunes.wellsAt(level))]),
  DuneUpgrade.sails => tr('{0} less time', [percent(1 - Dunes.sailsAt(level))]),
  DuneUpgrade.stalls => tr('x{0}', [formatRate(Dunes.stallsAt(level))]),
  DuneUpgrade.keepers => tr('{0} of {1} helpers', [
    level,
    Dunes.keepers.length,
  ]),
  DuneUpgrade.yard => tr('{0} loads each', [Dunes.yardAt(level)]),
  DuneUpgrade.hourglass => tr('Holds {0} min', [Dunes.bankAt(level)]),
};

IconData duneIcon(DuneUpgrade u) => switch (u) {
  DuneUpgrade.caravans => Icons.sailing_rounded,
  DuneUpgrade.masters => Icons.person_rounded,
  DuneUpgrade.saddles => Icons.shopping_bag_rounded,
  DuneUpgrade.wells => Icons.water_drop_rounded,
  DuneUpgrade.sails => Icons.air_rounded,
  DuneUpgrade.stalls => Icons.storefront_rounded,
  DuneUpgrade.keepers => Icons.water_rounded,
  DuneUpgrade.yard => Icons.warehouse_rounded,
  DuneUpgrade.hourglass => Icons.hourglass_bottom_rounded,
};

/// Whether sleep sand can be sent there: the player knows the place.
bool lullOpen(GameState g, Lull l) => switch (l) {
  Lull.town => true,
  Lull.coral => g.islands.visited.contains(IslandId.sleepsea),
  Lull.crops => g.islands.visited.contains(IslandId.stargarden),
};

int dunesAffordable(DunesState s) => [
  for (final u in DuneUpgrade.values)
    if (DunesRules.canBuy(s, u)) u,
].length;

class DuneUpgradeRow extends ConsumerWidget {
  const DuneUpgradeRow(this.upgrade, {super.key});

  final DuneUpgrade upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => DunesRules.of(m.game!)));
    final def = Dunes.upgrades[upgrade]!;
    final level = s.level(upgrade);
    final cost = DunesRules.cost(s, upgrade);
    return UpgradeRow(
      icon: duneIcon(upgrade),
      accent: duneGold,
      name: def.name,
      level: level,
      single: false,
      what: def.what,
      now: duneEffect(upgrade, level),
      next: cost == null ? null : duneEffect(upgrade, level + 1),
      buy: BuyButton(
        key: Key('dunes-buy-${upgrade.name}'),
        label: '',
        cost: cost,
        have: s.sand,
        icon: 'cur_glimmer',
        color: duneGold,
        format: formatNumber,
        semanticLabel: def.name,
        lockedText: DunesRules.unlocked(s, upgrade)
            ? null
            : upgrade == DuneUpgrade.masters
            ? 'Another caravan first'
            : tr('Reach {0} first', [tr(Dunes.ringNames[def.needsRing])]),
        onBuy: () => ref.read(gameProvider.notifier).buyDunes(upgrade),
      ),
    );
  }
}

/// Glimmer sand and sleep sand in hand.
class DunesPurse extends ConsumerWidget {
  const DunesPurse({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (sand, sleep) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        return (formatNumber(s.sand), s.sleep);
      }),
    );
    return Purse(
      items: [
        ('cur_glimmer', tr('{0} glimmer sand', [sand])),
        ('cur_sleep_sand', tr('{0} sleep sand', [formatCount(sleep)])),
      ],
    );
  }
}

/// A picture, a name, a few lines and maybe a button: the row most of the
/// Dunes' sheets are made of.
class DuneRow extends StatelessWidget {
  const DuneRow({
    super.key,
    required this.picture,
    required this.title,
    this.lines = const [],
    this.accent,
    this.height = 48,
    this.trailing,
  });

  final String picture;
  final String title;

  /// The first line takes the accent colour.
  final List<String> lines;
  final Color? accent;
  final double height;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(
          width: height * 1.15,
          child: Center(child: IslandPic(picture, height: height)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(title, style: baloo(15, weight: 800, height: 1.15)),
              for (final (i, l) in lines.indexed)
                Txt(
                  l,
                  style: baloo(
                    14,
                    weight: i == 0 && accent != null ? 700 : 500,
                    height: 1.2,
                    color: i == 0 ? accent ?? Palette.textDim : Palette.textDim,
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    ),
  );
}
