import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import 'common.dart';

/// Text for each tutorial step, and the tab the step happens on.
const tutorialSteps = [
  ('Tap Flying dreams to spin your first dream.', 0),
  ('Buy a second level of Flying dreams.', 0),
  ('Unlock Sweet dreams.', 0),
  ('Hire Pip in Helpers. Pip spins Flying dreams for you.', 2),
  ('Open Upgrades and buy one.', 1),
];

/// The bottom tabs' names, for "the next step is on ..." pointers.
const tabNames = ['Town', 'Upgrades', 'Helpers', 'Dawn', 'Shop'];

/// One-time hints shown when something new unlocks.
enum Hint { upgrade, dawn, shop }

/// The soft pointer: a glowing banner with a bouncing arrow, one step at a
/// time, with Skip. After the tutorial it shows one-time hints.
class TutorialBanner extends ConsumerWidget {
  const TutorialBanner({super.key});

  static Hint? pendingHint(GameState g) {
    if (g.tutorialStep < GameState.tutorialDone) return null;
    if (!g.hintsSeen.contains(Hint.upgrade.name) &&
        g.stats.upgradesBought == 0 &&
        List.generate(
          g.looms.length,
          (i) => i,
        ).any((i) => Engine.canBuyLoomUpgrade(g, i))) {
      return Hint.upgrade;
    }
    if (!g.hintsSeen.contains(Hint.dawn.name) && Economy.canDawn(g)) {
      return Hint.dawn;
    }
    if (!g.hintsSeen.contains(Hint.shop.name) && g.stars >= 30) {
      return Hint.shop;
    }
    return null;
  }

  /// Dreamlight the current tutorial step needs, or null when the step
  /// needs no saving up (the first tap).
  static double? goalCost(GameState g) {
    switch (g.tutorialStep) {
      case 1:
        return Economy.levelCost(Engine.loomDef(g, 0), g.looms[0].level);
      case 2:
        return Engine.loomDef(g, 1).baseCost;
      case 3:
        return Economy.helperCostFor(g, 0);
      case 4:
        double? best;
        for (var i = 0; i < g.looms.length; i++) {
          if (!g.looms[i].owned) continue;
          final c = Engine.loomUpgradeCost(g, i);
          if (c != null && (best == null || c < best)) best = c;
        }
        return best;
      default:
        return null;
    }
  }

  static const _hintText = {
    Hint.upgrade: ('An upgrade is ready in Upgrades: x3 output!', 1),
    Hint.dawn: (
      'Dawn is ready. End the night for moonstones that last forever.',
      3,
    ),
    Hint.shop: ('You have stars to spend on boosts in the Shop.', 4),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final current = ref.watch(gameProvider.select((m) => m.tab));
    final c = ref.read(gameProvider.notifier);
    String text;
    int tab;
    double? goal;
    var pointing = false;
    VoidCallback onClose;
    String closeLabel;
    if (g.tutorialStep < GameState.tutorialDone) {
      (text, tab) = tutorialSteps[g.tutorialStep];
      goal = goalCost(g);
      if (tab != current) {
        // The step can't be done here (it covered the Shop list on small
        // phones): a one-line pointer to its tab instead.
        text = 'Next step is on the ${tabNames[tab]} tab. Tap to go there.';
        goal = null;
        pointing = true;
      }
      onClose = c.skipTutorial;
      closeLabel = 'Skip';
    } else {
      final hint = pendingHint(g);
      if (hint == null) return const SizedBox.shrink();
      (text, tab) = _hintText[hint]!;
      onClose = () => c.markHint(hint.name);
      closeLabel = 'Got it';
    }
    // Steps and hints are short, but at 2x text on a small phone they could
    // push the town and the list off screen: past a third of the height,
    // the banner shrinks to fit.
    return ShrinkToFit(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
        child: Material(
          key: const Key('tutorial'),
          color: Palette.cardHigh,
          borderRadius: BorderRadius.circular(16),
          elevation: 4,
          shadowColor: Palette.moonGold,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => c.setTab(tab),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              child: Row(
                children: [
                  _Bounce(
                    child: Icon(
                      pointing
                          ? Icons.arrow_downward_rounded
                          : Icons.touch_app_rounded,
                      key: Key(pointing ? 'tutorial-pointer' : 'tutorial-hand'),
                      color: Palette.moonGold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          key: const Key('tutorial-text'),
                          style: baloo(14, weight: 600),
                        ),
                        // Saving up: show how close it is, so a wait never
                        // feels like being stuck.
                        if (goal != null && g.dreamlight < goal) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: SoftBar(
                                  key: const Key('tutorial-progress'),
                                  value: (g.dreamlight / goal).clamp(0.0, 1.0),
                                  color: Palette.moonGold,
                                  height: 5,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                flex: 2,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '${Economy.format(g.dreamlight, g)} / ${Economy.format(goal, g)}',
                                    key: const Key('tutorial-goal'),
                                    maxLines: 1,
                                    style: baloo(11, color: Palette.textDim),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  TextButton(
                    key: const Key('tutorial-close'),
                    onPressed: onClose,
                    child: Text(closeLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bounce extends StatefulWidget {
  const _Bounce({required this.child});

  final Widget child;

  @override
  State<_Bounce> createState() => _BounceState();
}

class _BounceState extends State<_Bounce> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Holds still with "remove animations" on.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c
        ..stop()
        ..value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, -4 * _c.value), child: child),
    child: widget.child,
  );
}
