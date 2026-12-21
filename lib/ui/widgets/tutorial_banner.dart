import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';

/// Text for each tutorial step, and the tab the step happens on.
const tutorialSteps = [
  ('Tap Flying dreams to spin your first dream.', 0),
  ('Buy a second level of Flying dreams.', 0),
  ('Unlock Sweet dreams.', 0),
  ('Hire Pip in Helpers. Pip spins Flying dreams for you.', 2),
  ('Open Upgrades and buy one.', 1),
];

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
    final c = ref.read(gameProvider.notifier);
    String text;
    int tab;
    VoidCallback onClose;
    String closeLabel;
    if (g.tutorialStep < GameState.tutorialDone) {
      (text, tab) = tutorialSteps[g.tutorialStep];
      onClose = c.skipTutorial;
      closeLabel = 'Skip';
    } else {
      final hint = pendingHint(g);
      if (hint == null) return const SizedBox.shrink();
      (text, tab) = _hintText[hint]!;
      onClose = () => c.markHint(hint.name);
      closeLabel = 'Got it';
    }
    return Padding(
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
                const _Bounce(
                  child: Icon(Icons.touch_app_rounded, color: Palette.moonGold),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    key: const Key('tutorial-text'),
                    style: baloo(14, weight: 600),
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
  void initState() {
    super.initState();
    _c.repeat(reverse: true);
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
