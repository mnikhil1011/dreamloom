import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../config/companions.dart';
import '../minigames/mini_art.dart';
import 'companion_float.dart';
import 'companion_info.dart';
import 'companion_nook.dart';
import '../../ui/widgets/txt.dart';

/// The active companion floating and bobbing in a corner of the world,
/// tappable to open the Companion Nook. Nothing shows without one.
///
/// Put it in a [Stack] over the world, filling it (e.g. with
/// `Positioned.fill`): it aligns itself to [alignment] inside [padding],
/// and only the companion takes taps, so the world under the rest of it
/// stays interactive. A second active companion floats a little behind.
class ActiveCompanionOverlay extends ConsumerStatefulWidget {
  const ActiveCompanionOverlay({
    super.key,
    this.alignment = Alignment.bottomLeft,
    this.padding = const EdgeInsets.fromLTRB(12, 0, 12, 96),
    this.size = 72,
    this.animate = true,
    this.art,
  });

  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry padding;
  final double size;

  /// False keeps it still (tests: a repeating animation never settles).
  final bool animate;
  final MiniArt? art;

  @override
  ConsumerState<ActiveCompanionOverlay> createState() =>
      _ActiveCompanionOverlayState();
}

class _ActiveCompanionOverlayState extends ConsumerState<ActiveCompanionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final MiniArt _art = widget.art ?? MiniArt.instance;
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _c.duration = Duration(milliseconds: _reduce ? 5200 : 2600);
    _sync();
  }

  void _sync() {
    final active = ref.read(gameProvider).game?.companions.active ?? const [];
    if (active.isEmpty || !widget.animate) {
      _c.stop();
      return;
    }
    unawaited(
      _art.ensure([for (final id in active) ...MiniSprites.companionFloat(id)]),
    );
    if (!_c.isAnimating) unawaited(_c.repeat());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(
      gameProvider.select((m) => m.game?.companions.active ?? const <String>[]),
    );
    if (active.isEmpty) return const SizedBox.shrink();
    // Start (or stop) the bob when the active list changes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
    final s = widget.size;
    final first = Companions.byId[active.first]!;
    final second = active.length > 1 ? Companions.byId[active[1]] : null;
    final names = second == null
        ? tr(first.name)
        : tr('{0} and {1}', [first.name, second.name]);
    return Padding(
      padding: widget.padding,
      child: Align(
        alignment: widget.alignment,
        child: Semantics(
          button: true,
          label: tr('{0} {1} with you. Open the Companion Nook', [
            names,
            second == null ? 'is' : 'are',
          ]),
          excludeSemantics: true,
          child: GestureDetector(
            key: const Key('active-companion'),
            behavior: HitTestBehavior.opaque,
            onTap: () => showCompanionNook(context, ref),
            child: SizedBox(
              width: second == null ? s : s * 1.55,
              height: s * 1.1,
              child: Stack(
                children: [
                  if (second != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      width: s * 0.75,
                      height: s * 0.82,
                      child: _float(second, phase: 0.5),
                    ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    width: s,
                    height: s * 1.1,
                    child: _float(first),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _float(CompanionDef def, {double phase = 0}) => RepaintBoundary(
    child: CustomPaint(
      painter: SpriteFloatPainter(
        anim: phase == 0 ? _c : _c.drive(_Shift(phase)),
        art: _art,
        frames: MiniSprites.companionFloat(def.id),
        color: familyColor(def.family),
        reduce: _reduce,
        seconds: 2.6,
      ),
    ),
  );
}

/// Shifts an animation's phase (so two companions don't bob in step).
class _Shift extends Animatable<double> {
  const _Shift(this.by);
  final double by;

  @override
  double transform(double t) => (t + by) % 1.0;
}
