import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/roster.dart';
import '../islands/island_art.dart';
import '../widgets/bounce.dart';
import '../widgets/txt.dart';

/// The colour and the picture of each kind of building (1.9).
extension GroupLook on BuildGroup {
  Color get color => switch (this) {
    BuildGroup.homes => const Color(0xFFFFCFA0),
    BuildGroup.gather => const Color(0xFF7FB8F5),
    BuildGroup.weave => const Color(0xFFF58A78),
    BuildGroup.deliver => const Color(0xFF52CDC2),
    BuildGroup.fun => const Color(0xFFF58FAA),
    BuildGroup.helpers => const Color(0xFFB79CFF),
  };

  String get picture => switch (this) {
    BuildGroup.homes => 'props/pick_home',
    BuildGroup.gather => 'props/pick_drop',
    BuildGroup.weave => 'props/pick_spool',
    BuildGroup.deliver => 'props/pick_card',
    BuildGroup.fun => 'props/show_puppet',
    BuildGroup.helpers => 'props/pick_hammer',
  };
}

/// The pinned row of six kinds over the Build and Upgrades menus: any
/// building is two taps away. A dot = something new can be done there.
class GroupTabs extends StatelessWidget {
  const GroupTabs({
    super.key,
    required this.selected,
    required this.onTap,
    this.dots = const {},
  });

  final BuildGroup selected;
  final ValueChanged<BuildGroup> onTap;
  final Set<BuildGroup> dots;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
    child: Row(
      key: const Key('group-tabs'),
      children: [
        for (final b in BuildGroup.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: b == selected,
              label: tr(b.label),
              excludeSemantics: true,
              child: Bounce(
                key: Key('group-${b.name}'),
                onTap: () => onTap(b),
                child: _Tab(b, on: b == selected, dot: dots.contains(b)),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab(this.group, {required this.on, required this.dot});

  final BuildGroup group;
  final bool on;
  final bool dot;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 2),
    padding: const EdgeInsets.fromLTRB(2, 5, 2, 3),
    decoration: BoxDecoration(
      color: on ? group.color.withValues(alpha: 0.30) : const Color(0x22F4F1FF),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: on ? group.color : const Color(0x33F4F1FF),
        width: on ? 2 : 1.2,
      ),
    ),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 32,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: on ? 1 : 0.8,
                  child: IslandPic(group.picture, height: 32),
                ),
                if (dot)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: Container(
                      key: Key('group-dot-${group.name}'),
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Palette.moonGold,
                        shape: BoxShape.circle,
                        border: Border.all(color: Palette.skyTop, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Txt(
              group.label,
              maxLines: 1,
              style: baloo(
                14,
                weight: on ? 800 : 600,
                height: 1.2,
                color: on ? Palette.text : Palette.textDim,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
