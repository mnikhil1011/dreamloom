import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../game/engine/helper_cards.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/txt.dart';
import 'island_art.dart';

/// Pieces every island's page is put together from (1.6), so that each one
/// works the way the last one did.

/// One currency at the top of an island; a tap explains it.
class MoneyChip extends StatelessWidget {
  const MoneyChip({
    super.key,
    required this.icon,
    required this.text,
    required this.say,
    required this.onTap,
  });

  final String icon;
  final String text;

  /// What a screen reader says ("12 stardust").
  final String say;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: say,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameIcon(icon, size: 24),
            const SizedBox(width: 5),
            Txt(text, style: baloo(17, weight: 800).tabular),
          ],
        ),
      ),
    ),
  );
}

/// A small framed word beside the money: a rank, a week, a count.
class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.text,
    required this.onTap,
    this.color = Palette.moonGold,
  });

  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        alignment: Alignment.center,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0x9917143E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child: Txt(text, style: baloo(14, weight: 800, color: color)),
        ),
      ),
    ),
  );
}

/// The money line: it shrinks rather than wraps.
class MoneyRow extends StatelessWidget {
  const MoneyRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            for (final (i, w) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 16),
              w,
            ],
          ],
        ),
      ),
    ),
  );
}

/// The guide's next step, with its reward once it is done.
class GuideStrip extends StatelessWidget {
  const GuideStrip({
    super.key,
    required this.id,
    required this.picture,
    required this.title,
    required this.text,
    required this.ready,
    required this.rewards,
    required this.accent,
    required this.onClaim,
  });

  final String id;
  final String picture;
  final String title;
  final String text;
  final bool ready;

  /// Icon and amount.
  final List<(String, String)> rewards;
  final Color accent;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
    child: Container(
      key: Key('$id-goal'),
      padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
      decoration: BoxDecoration(
        color: const Color(0xD917143E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ready ? Palette.moonGold : accent.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          IslandPic(picture, height: 46),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  ready ? 'Well done!' : title,
                  style: baloo(14, color: Palette.textDim, height: 1.1),
                ),
                Txt(text, style: baloo(15, weight: 700, height: 1.15)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (ready)
            PopButton(
              key: Key('$id-goal-claim'),
              minWidth: 72,
              semanticLabel: 'Claim the reward',
              onPressed: onClaim,
              child: const Txt('Claim'),
            )
          else
            Column(
              children: [
                for (final (icon, amount) in rewards)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameIcon(icon, size: 16),
                      const SizedBox(width: 3),
                      Txt(amount, style: baloo(14, weight: 700).tabular),
                    ],
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

class NavItem {
  const NavItem(this.id, this.label, this.icon, this.count, this.onTap);
  final String id;
  final String label;
  final IconData icon;

  /// What waits there.
  final int count;
  final VoidCallback onTap;
}

/// An island's places along the bottom, with a badge for what waits.
class IslandNav extends StatelessWidget {
  const IslandNav({super.key, required this.island, required this.items});

  final String island;
  final List<NavItem> items;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xD9221E52),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        for (final i in items)
          Expanded(
            child: Semantics(
              button: true,
              label: i.count == 0
                  ? tr(i.label)
                  : tr('{0}, {1} ready', [tr(i.label), i.count]),
              excludeSemantics: true,
              child: InkWell(
                key: Key('$island-nav-${i.id}'),
                borderRadius: BorderRadius.circular(14),
                onTap: i.onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CountBadge(
                        count: i.count,
                        child: Icon(i.icon, color: Palette.text, size: 26),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Txt(i.label, style: baloo(14, weight: 700)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A sheet of an island: its title, the money in hand, a scrolling body.
class IslandSheet extends StatelessWidget {
  const IslandSheet({
    super.key,
    required this.id,
    required this.title,
    this.help,
    this.purse,
    required this.children,
  });

  final String id;
  final String title;
  final String? help;
  final Widget? purse;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    key: Key('$id-sheet'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SheetTitle(title, help: help),
      ?purse,
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          children: children,
        ),
      ),
    ],
  );
}

/// "12.4K stardust" at the top of a sheet that spends it.
class Purse extends StatelessWidget {
  const Purse({super.key, required this.items});

  /// Icon and words.
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Wrap(
      spacing: 16,
      children: [
        for (final (icon, text) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameIcon(icon, size: 22),
              const SizedBox(width: 5),
              Flexible(child: Txt(text, style: baloo(16, weight: 800).tabular)),
            ],
          ),
      ],
    ),
  );
}

/// One upgrade: what it does now, what the next level does, its price.
class UpgradeRow extends StatelessWidget {
  const UpgradeRow({
    super.key,
    required this.icon,
    required this.accent,
    required this.name,
    required this.level,
    required this.single,
    required this.what,
    required this.now,
    required this.next,
    required this.buy,
  });

  final IconData icon;
  final Color accent;
  final String name;
  final int level;

  /// Bought once: no level is shown.
  final bool single;
  final String what;
  final String now;
  final String? next;
  final Widget buy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, color: accent, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(
                single ? tr(name) : tr('{0} · Lv\u00A0{1}', [tr(name), level]),
                style: baloo(15, weight: 800, height: 1.15),
              ),
              Txt(what, style: baloo(14, color: Palette.textDim, height: 1.2)),
              Txt(
                next == null ? now : '$now → $next',
                style: baloo(14, weight: 700, color: accent, height: 1.25),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        buy,
      ],
    ),
  );
}

/// A heading inside a sheet, with an optional "?".
class IslandHeading extends StatelessWidget {
  const IslandHeading(this.text, {super.key, this.help});

  final String text;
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

/// A full-width button of an island's own colour.
class WideButton extends StatelessWidget {
  const WideButton({
    super.key,
    required this.color,
    required this.text,
    required this.onPressed,
  });

  final Color color;
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => PopButton(
    minWidth: double.infinity,
    maxWidth: double.infinity,
    color: color,
    onPressed: onPressed,
    child: Txt(text),
  );
}

/// One of an island's people: the card, what it does, and "Level up".
class CrewCard extends ConsumerWidget {
  const CrewCard({
    super.key,
    required this.id,
    required this.name,
    required this.picture,
    required this.effect,
    required this.levelKey,
    this.line,
  });

  /// The helper card's id.
  final String id;
  final String name;
  final String picture;

  /// "{0}% more stardust", for the level it has.
  final String Function(int level) effect;
  final Key levelKey;
  final String? line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final card = HelperCards.of(g, id);
    final rarity = Rarity.values[card.rarity];
    final need = HelperCards.copiesForNext(g, id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          IslandPic(picture, height: 60),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  tr('{0} · Lv {1}', [name, card.level]),
                  style: baloo(16, weight: 800),
                ),
                Txt(
                  '${tr(rarityName(rarity))} · ${effect(card.level)}',
                  style: baloo(14, weight: 700, color: rarityColor(rarity)),
                ),
                if (line != null)
                  Txt(line!, style: baloo(14, color: Palette.textDim)),
                if (need != null)
                  Txt(
                    tr('{0} of {1} cards to the next step', [
                      card.copies,
                      need,
                    ]),
                    style: baloo(14, color: Palette.textDim),
                  ),
              ],
            ),
          ),
          if (HelperCards.canLevelUp(g, id))
            PopButton(
              key: levelKey,
              minWidth: 72,
              semanticLabel: tr('Level up {0}', [name]),
              onPressed: () => ref.read(gameProvider.notifier).levelUpCard(id),
              child: const Txt('Level up'),
            ),
        ],
      ),
    );
  }
}

/// An island's companion: its level, or what brings it.
class IslandFriendTile extends StatelessWidget {
  const IslandFriendTile({
    super.key,
    required this.id,
    required this.name,
    required this.gives,
    required this.how,
    required this.steps,
    required this.level,
    required this.have,
  });

  final String id;
  final String name;
  final String gives;

  /// What raises it, with {0} for the count.
  final String how;
  final List<int> steps;
  final int level;
  final int have;

  @override
  Widget build(BuildContext context) {
    final next = level < steps.length
        ? tr('{0} of {1}', [
            have,
            tr(how, [steps[level]]),
          ])
        : null;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: SizedBox(
        width: 56,
        child: IslandPic(id, height: 48, silhouette: level == 0),
      ),
      title: Txt(
        level == 0 ? '?' : tr('{0} · Lv {1}', [tr(name), level]),
        style: baloo(15, weight: 800),
      ),
      subtitle: Txt(
        [if (level > 0) tr(gives), ?next].join(' · '),
        style: baloo(14, color: Palette.textDim),
      ),
    );
  }
}
