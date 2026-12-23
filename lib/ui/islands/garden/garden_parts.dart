import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/garden_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';

/// Small pieces the Stargarden's page and sheets share.

const Color gardenPink = Color(0xFFF2A7D8);

String starPic(int kind) => 'star_$kind';

/// "5 min", "2 h", "1 day": how long a star takes, in round numbers.
String growTime(int minutes) => minutes < 60
    ? tr('{0} min', [minutes])
    : minutes < 1440
    ? tr('{0} h', [minutes ~/ 60])
    : minutes < 2880
    ? tr('1 day')
    : tr('{0} days', [minutes ~/ 1440]);

/// Short enough to stand under a bed: "4m", "7h", "2d".
String shortLeft(Duration d) {
  final m = (d.inSeconds / 60).ceil();
  return m < 60
      ? '${m}m'
      : m < 60 * 48
      ? '${(m / 60).ceil()}h'
      : '${(m / 1440).ceil()}d';
}

/// A star (or its shadow, while unknown) in a square, with words below.
class StarTile extends StatelessWidget {
  const StarTile({
    super.key,
    required this.kind,
    required this.label,
    this.known = true,
    this.selected = false,
    this.dim = false,
    this.mark = false,
    this.size = 46,
    this.say,
    this.onTap,
  });

  final int kind;
  final String label;
  final bool known;
  final bool selected;
  final bool dim;

  /// A small light in the corner: something can be done with it.
  final bool mark;
  final double size;
  final String? say;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    label:
        say ??
        (known ? '${tr(Stargarden.nameOf(kind))}: ${tr(label)}' : tr(label)),
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        decoration: BoxDecoration(
          color: selected
              ? gardenPink.withValues(alpha: 0.28)
              : const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? gardenPink : const Color(0x22FFFFFF),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                Center(
                  child: Opacity(
                    opacity: dim ? 0.4 : 1,
                    child: IslandPic(
                      starPic(kind),
                      height: size,
                      silhouette: !known,
                    ),
                  ),
                ),
                if (mark)
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Palette.moonGold,
                    size: 16,
                  ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Txt(label, style: baloo(14, weight: 700).tabular),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tiles in even columns, as many as fit.
class StarWrap extends StatelessWidget {
  const StarWrap({super.key, required this.children, this.tile = 70});

  final List<Widget> children;
  final double tile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 6.0;
      final n = ((box.maxWidth + gap) / (tile + gap)).floor().clamp(3, 12);
      final w = (box.maxWidth - gap * (n - 1)) / n;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final c in children) SizedBox(width: w - 0.01, child: c),
        ],
      );
    },
  );
}

/// What a level of [u] does, in numbers.
String gardenEffect(GardenUpgrade u, int level) => switch (u) {
  GardenUpgrade.greenhouse => tr('{0} of {1} families', [
    Stargarden.familiesAt(level),
    Stargarden.families.length,
  ]),
  GardenUpgrade.plots => tr('{0} plots', [Stargarden.plotsAt(level)]),
  GardenUpgrade.soil => tr('x{0}', [formatRate(Stargarden.soilAt(level))]),
  GardenUpgrade.mist => tr('{0}% less time', [
    (Stargarden.mistCut(level) * 100).round(),
  ]),
  GardenUpgrade.gardener => tr('{0} of {1} gardeners', [
    level,
    Stargarden.gardeners.length,
  ]),
  GardenUpgrade.barn => tr('{0} harvests a plot', [Stargarden.barnAt(level)]),
  GardenUpgrade.cloud => tr('{0} plots misted', [
    level * Stargarden.plotsPerGardener,
  ]),
  GardenUpgrade.pollinator => tr('Crosses at once: {0}', [1 + level]),
};

IconData gardenIcon(GardenUpgrade u) => switch (u) {
  GardenUpgrade.greenhouse => Icons.house_rounded,
  GardenUpgrade.plots => Icons.grid_view_rounded,
  GardenUpgrade.soil => Icons.grass_rounded,
  GardenUpgrade.mist => Icons.water_drop_rounded,
  GardenUpgrade.gardener => Icons.person_rounded,
  GardenUpgrade.barn => Icons.warehouse_rounded,
  GardenUpgrade.cloud => Icons.cloud_rounded,
  GardenUpgrade.pollinator => Icons.local_florist_rounded,
};

class GardenUpgradeRow extends ConsumerWidget {
  const GardenUpgradeRow(this.upgrade, {super.key});

  final GardenUpgrade upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => GardenRules.of(m.game!)));
    final def = Stargarden.upgrades[upgrade]!;
    final level = s.level(upgrade);
    final cost = GardenRules.cost(s, upgrade);
    // The next greenhouse says whose it is.
    final family = upgrade == GardenUpgrade.greenhouse && cost != null
        ? Stargarden.families[Stargarden.familiesAt(level)]
        : null;
    return UpgradeRow(
      icon: gardenIcon(upgrade),
      accent: gardenPink,
      name: def.name,
      level: level,
      single: false,
      what: family == null
          ? def.what
          : tr('A home for the {0}: “{1}”', [tr(family.name), tr(family.what)]),
      now: gardenEffect(upgrade, level),
      next: cost == null ? null : gardenEffect(upgrade, level + 1),
      buy: BuyButton(
        key: Key('garden-buy-${upgrade.name}'),
        label: '',
        cost: cost,
        have: s.dust,
        icon: 'cur_stardust',
        color: gardenPink,
        format: formatNumber,
        semanticLabel: def.name,
        lockedText: GardenRules.unlocked(s, upgrade)
            ? null
            : 'Another greenhouse first',
        onBuy: () => ref.read(gameProvider.notifier).buyGarden(upgrade),
      ),
    );
  }
}

int gardenAffordable(GardenState s) => [
  for (final u in GardenUpgrade.values)
    if (GardenRules.canBuy(s, u)) u,
].length;

/// Stardust and starfruit in hand.
class GardenPurse extends ConsumerWidget {
  const GardenPurse({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (dust, fruit) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (formatNumber(s.dust), s.fruit);
      }),
    );
    return Purse(
      items: [
        ('cur_stardust', tr('{0} stardust', [dust])),
        ('cur_starfruit', tr('{0} starfruit', [formatCount(fruit)])),
      ],
    );
  }
}

/// What a cross needs besides its parents, in words; null for nothing.
String? needText(int kind) => switch (Stargarden.needOf(kind)) {
  NeedsPearl(:final grade) => tr('Uses a {0} or finer from the Sleepsea.', [
    tr(Sleepsea.pearls[grade].name),
  ]),
  NeedsShower() => tr('Only while stars fall: on Saturdays and Sundays.'),
  NeedsSeason(:final season) => tr('Only in {0}.', [
    tr(Stargarden.seasonNames[season.index]),
  ]),
  null => null,
};
