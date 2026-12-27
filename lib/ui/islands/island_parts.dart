import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/islands.dart';
import '../../core/number_format.dart';
import '../../game/engine/helper_cards.dart';
import '../guide/game_guide.dart';
import '../home/resources.dart';
import '../screens/event_screen.dart';
import '../widgets/bubble.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/fly.dart';
import '../widgets/offer_strip.dart';
import '../widgets/pulse.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'island_art.dart';
import 'keeper_lines.dart';
import 'world_map.dart';

/// Pieces every island's page is put together from (1.6), so that each one
/// works the way the last one did.

/// The dark glass that everything floating over a scene lies on: dark
/// enough to read on any picture, with a thin light edge.
class HudPill extends StatelessWidget {
  const HudPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    this.edge = const Color(0x66E9DCFF),
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color edge;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: Palette.hud,
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: edge, width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59050418),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Padding(padding: padding, child: child),
  );
}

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
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Center(
          widthFactor: 1,
          child: Counter(
            icon: icon,
            child: HudPill(
              padding: const EdgeInsets.fromLTRB(4, 3, 12, 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GameIcon(icon, size: 28),
                  const SizedBox(width: 5),
                  Txt(
                    text,
                    style: baloo(17, weight: 800, height: 1.25).tabular,
                  ),
                ],
              ),
            ),
          ),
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
        child: HudPill(
          edge: color,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Txt(
            text,
            style: baloo(14, weight: 800, color: color, height: 1.3),
          ),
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
    padding: const EdgeInsets.only(left: 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            for (final (i, w) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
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
    padding: const EdgeInsets.fromLTRB(4, 0, 10, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        key: Key('$id-goal'),
        constraints: const BoxConstraints(maxWidth: 420),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The keeper themselves, saying it.
            PulseRing(active: ready, child: IslandPic(picture, height: 58)),
            const SizedBox(width: 2),
            Flexible(
              child: HudPill(
                edge: ready ? Palette.moonGold : accent.withValues(alpha: 0.6),
                radius: 18,
                padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Txt(
                        text,
                        style: baloo(15, weight: 700, height: 1.15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (ready)
                      Builder(
                        builder: (context) => PopButton(
                          key: Key('$id-goal-claim'),
                          minWidth: 72,
                          semanticLabel: 'Claim the reward',
                          onPressed: () {
                            for (final (icon, _) in rewards) {
                              flyToCounter(
                                context,
                                icon: icon,
                                from: globalRect(context).center,
                              );
                            }
                            onClaim();
                          },
                          child: const Txt('Claim'),
                        ),
                      )
                    else
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (icon, amount) in rewards)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GameIcon(icon, size: 16),
                                const SizedBox(width: 3),
                                Txt(
                                  amount,
                                  style: baloo(14, weight: 700).tabular,
                                ),
                              ],
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class NavItem {
  const NavItem(this.id, this.label, this.picture, this.count, this.onTap);
  final String id;
  final String label;

  /// The islands picture on it.
  final String picture;

  /// What waits there.
  final int count;
  final VoidCallback onTap;
}

/// An island's places along the bottom: a big picture each, with a badge
/// for what waits there, and the way to the other islands at the end.
class IslandNav extends StatelessWidget {
  const IslandNav({
    super.key,
    required this.island,
    required this.items,
    this.accent = Palette.moonGold,
  });

  final String island;
  final List<NavItem> items;
  final Color accent;

  @override
  Widget build(BuildContext context) => HudPill(
    radius: 24,
    edge: accent.withValues(alpha: 0.55),
    padding: const EdgeInsets.fromLTRB(4, 2, 4, 3),
    child: Row(
      children: [
        for (final i in items)
          Expanded(
            child: DockButton(
              key: Key('$island-nav-${i.id}'),
              label: i.label,
              count: i.count,
              onTap: i.onTap,
              picture: IslandPic(i.picture, height: 40),
            ),
          ),
        const IslandsDockButton(),
      ],
    ),
  );
}

/// One big picture button of a bottom bar. It hops when pressed.
class DockButton extends StatefulWidget {
  const DockButton({
    super.key,
    required this.label,
    required this.count,
    required this.picture,
    required this.onTap,
    this.selected,
  });

  final String label;
  final int count;
  final Widget picture;
  final VoidCallback onTap;

  /// Whether the player is there now; null where the bar has no such place.
  final bool? selected;

  @override
  State<DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<DockButton> {
  bool _down = false;

  void _press(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.selected,
    label: widget.count == 0
        ? tr(widget.label)
        : tr('{0}, {1} ready', [tr(widget.label), widget.count]),
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press(true),
      onTapCancel: () => _press(false),
      onTap: () {
        _press(false);
        widget.onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 62, minWidth: 48),
        decoration: widget.selected ?? false
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF8C74DC), Color(0xFF6450B8)],
                ),
                border: Border.all(color: const Color(0xCCFFE3A0), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x55FFD977), blurRadius: 10),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: _down
                  ? 0.86
                  : widget.selected ?? false
                  ? 1.1
                  : 1,
              duration: const Duration(milliseconds: 90),
              child: CountBadge(count: widget.count, child: widget.picture),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Txt(
                  widget.label,
                  style: baloo(
                    14,
                    weight: 700,
                    height: 1.2,
                    color: widget.selected ?? false
                        ? Palette.windowGlow
                        : Palette.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The frame of every island: its scene fills the screen, and only a few
/// things float over it.
class IslandFrame extends StatelessWidget {
  const IslandFrame({
    super.key,
    required this.id,
    required this.scene,
    required this.money,
    required this.goal,
    required this.bottom,
    this.bottomShare = 0.5,
  });

  final IslandId id;
  final Widget scene;
  final List<Widget> money;

  /// The keeper's next step.
  final Widget goal;
  final List<Widget> bottom;

  /// How much of the screen the bottom may take before it shrinks.
  final double bottomShare;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(child: scene),
      // The top is a little darker, so the counters read on any sky.
      const Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 130,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99100D30), Color(0x00100D30)],
              ),
            ),
          ),
        ),
      ),
      SafeArea(
        child: Column(
          children: [
            ReadableWidth(
              child: ShrinkToFit(
                maxFraction: 0.26,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: MoneyRow(children: [...money, const _Stars()]),
                        ),
                        const FestivalButton(),
                        GuideButton(page: GuidePage.values[id.index + 1]),
                      ],
                    ),
                    goal,
                  ],
                ),
              ),
            ),
            // The keeper's story line floats over the scene.
            Expanded(
              child: ReadableWidth(
                child: Stack(
                  children: [
                    Align(alignment: Alignment.topLeft, child: KeeperLine(id)),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: SpeedButton(id),
                    ),
                  ],
                ),
              ),
            ),
            ReadableWidth(
              // On its side with huge text the controls shrink to fit.
              child: ShrinkToFit(
                maxFraction: bottomShare,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OfferStrip(place: id),
                      ...bottom,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// The stars travel with the player to every island.
class _Stars extends ConsumerWidget {
  const _Stars();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stars = ref.watch(gameProvider.select((m) => m.game!.stars));
    final text = formatNumber(stars.toDouble());
    return MoneyChip(
      key: const Key('island-stars'),
      icon: 'cur_star',
      text: text,
      say: tr('{0} stars', [text]),
      onTap: () => ResourceSheet.open(context, Resource.stars),
    );
  }
}

/// A sheet of an island: its title, the money in hand, a scrolling body.
class IslandSheet extends StatelessWidget {
  const IslandSheet({
    super.key,
    required this.id,
    required this.title,
    this.help,
    this.purse,
    this.picture,
    required this.children,
  });

  /// The islands picture beside its title.
  final String? picture;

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
      SheetTitle(
        title,
        help: help,
        purse: purse,
        picture: picture == null ? null : IslandPic(picture!, height: 64),
      ),
      const SizedBox(height: 4),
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

/// One upgrade of an island, as a card for a [TileGrid].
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
  Widget build(BuildContext context) => UpgradeTile(
    picture: Icon(icon, color: Palette.text, size: 26),
    accent: accent,
    name: name,
    level: single ? null : level,
    what: what,
    now: now,
    next: next,
    buy: buy,
    lit: buy is BuyButton && (buy as BuyButton).state == BuyState.ready,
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
