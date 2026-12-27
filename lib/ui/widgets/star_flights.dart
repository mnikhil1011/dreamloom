import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import 'common.dart';
import '../../ui/widgets/txt.dart';

/// Where the star counter sits, so stars can fly to it.
final starCounterKeyProvider = Provider<GlobalKey>((ref) => GlobalKey());

/// When stars come in while the town shows: a "+N stars" pill, and a few
/// stars that fly up to the counter.
class StarFlights extends ConsumerStatefulWidget {
  const StarFlights({super.key});

  @override
  ConsumerState<StarFlights> createState() => _StarFlightsState();
}

class _StarFlightsState extends ConsumerState<StarFlights>
    with SingleTickerProviderStateMixin {
  late final _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  int _gain = 0;

  /// Where the counter was on the screen when the gems came. Not asked for
  /// while building: the counter itself may be on its way out then.
  Offset? _counter;
  Timer? _clear;

  @override
  void dispose() {
    _clear?.cancel();
    _fly.dispose();
    super.dispose();
  }

  void _onStars(int? before, int after) {
    final gain = after - (before ?? after);
    // Only what arrives while the town is in view: claims in a sheet show
    // their own feedback there.
    if (gain <= 0 || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _clear?.cancel();
    _clear = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _gain = 0);
    });
    final box = ref
        .read(starCounterKeyProvider)
        .currentContext
        ?.findRenderObject();
    _counter = box is RenderBox && box.attached && box.hasSize
        ? box.localToGlobal(const Offset(14, 24))
        : null;
    setState(() => _gain = gain);
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _fly.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(gameProvider.select((m) => m.game!.stars), _onStars);
    if (_gain == 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final from = Offset(box.maxWidth / 2, box.maxHeight * 0.4);
          var to = Offset(box.maxWidth * 0.6, -30);
          final own = context.findRenderObject();
          if (_counter case final at? when own is RenderBox && own.hasSize) {
            to = own.globalToLocal(at);
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: from.dx - 90,
                top: from.dy,
                width: 180,
                child: Center(
                  child: Semantics(
                    key: const Key('star-gain'),
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.card.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Palette.moonGold, width: 2),
                      ),
                      child: Txt(
                        _gain == 1 ? '+1 gem' : tr('+{0} gems', [_gain]),
                        style: baloo(18, weight: 800, color: Palette.moonGold),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _fly,
                builder: (context, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (_fly.isAnimating)
                      for (var i = 0; i < _gain.clamp(1, 6); i++)
                        _star(i, from, to),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _star(int i, Offset from, Offset to) {
    final t = Curves.easeInOutCubic.transform(
      ((_fly.value - i * 0.07) / 0.6).clamp(0.0, 1.0),
    );
    // A gentle arc, each star a little wider than the last.
    final bend = Offset((i - 2.5) * 26, 0) * (4 * t * (1 - t));
    final at = Offset.lerp(from, to, t)! + bend;
    return Positioned(
      left: at.dx - 11,
      top: at.dy - 11,
      child: Opacity(
        opacity: t >= 1 ? 0 : 1,
        child: const GameIcon('cur_star', size: 22),
      ),
    );
  }
}
