import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../islands/island_art.dart';
import '../widgets/bounce.dart';
import '../widgets/offer_strip.dart';
import '../widgets/txt.dart';
import '../world/world_camera.dart';
import 'calm.dart';
import 'flow_strip.dart';
import 'goal_card.dart';
import 'home_controller.dart';
import 'hud.dart';
import 'town_map.dart';

/// Right above the dock (2.0): the mission, where the thumb is. An offer
/// takes its place while it lasts, so there is never more than one card.
class MissionSlot extends ConsumerStatefulWidget {
  const MissionSlot({super.key, required this.home});

  final HomeController home;

  @override
  ConsumerState<MissionSlot> createState() => _MissionSlotState();
}

class _MissionSlotState extends ConsumerState<MissionSlot> {
  /// The mission stays away a moment after an offer: a late second tap on
  /// the offer's button must not land on it.
  static const Duration _after = Duration(milliseconds: 1500);

  bool _away = false;
  Timer? _back;

  @override
  void dispose() {
    _back?.cancel();
    super.dispose();
  }

  bool _offers(AppModel m) =>
      m.game != null &&
      m.welcomeBack == null &&
      !m.showChest &&
      cardOffer(
            OfferRules.showing(
              m.game!,
              null,
              ref.read(gameProvider.notifier).now,
            ),
            ref.read(openVisitorProvider),
          ) !=
          null;

  @override
  Widget build(BuildContext context) {
    ref.watch(openVisitorProvider);
    ref.listen<bool>(gameProvider.select(_offers), (was, on) {
      _back?.cancel();
      if (!on && (was ?? false)) {
        _back = Timer(_after, () {
          if (mounted) setState(() => _away = false);
        });
      }
    });
    final shows = ref.watch(
      gameProvider.select(
        (m) => m.welcomeBack == null && !Calm.learning(m.game!),
      ),
    );
    final offer = ref.watch(gameProvider.select(_offers));
    if (offer) _away = true;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: OfferStrip(),
        ),
        if (shows && !_away)
          Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: MissionBar(home: widget.home),
            ),
          ),
      ],
    );
  }
}

/// A mission done drops its reward into the town: a parcel that bounces
/// beside the well until it is tapped. It never leaves the clear part of
/// the screen, wherever the map is.
class MissionParcel extends ConsumerWidget {
  const MissionParcel({super.key, required this.home});

  final HomeController home;

  static const double size = 68;

  /// Where it lies: by the well, between the icons at the sides, the bars
  /// and the mission.
  static Rect rectOf(HomeController home, Size box, EdgeInsets pad) {
    final well = TownMap.home;
    final at = home.camera.toScreen(WorldPoint(well.x + 1.1, well.z + 0.9, 0));
    const side = 84.0;
    final low = box.height - pad.bottom - 96 - size;
    final top = pad.top + FlowStrip.hud + 60;
    return Rect.fromLTWH(
      (at.dx - size / 2).clamp(side, math.max(side, box.width - side - size)),
      (at.dy - size).clamp(top, math.max(top, low)),
      size,
      size,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final number = ref.watch(
      gameProvider.select((m) {
        if (m.welcomeBack != null || Calm.learning(m.game!)) return null;
        final goal = GoalRules.current(m.game!);
        return goal != null && goal.done ? goal.number : null;
      }),
    );
    if (number == null) return const SizedBox.shrink();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pad = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: Listenable.merge([home, home.camera]),
        builder: (context, child) {
          if (home.selected != null) return const SizedBox.shrink();
          return Stack(
            children: [
              Positioned.fromRect(
                rect: rectOf(home, box.biggest, pad),
                child: child!,
              ),
            ],
          );
        },
        child: TweenAnimationBuilder<double>(
          key: ValueKey('parcel-$number'),
          tween: Tween(begin: still ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.bounceOut,
          builder: (context, v, child) => Transform.translate(
            offset: Offset(0, -220 * (1 - v)),
            child: Opacity(opacity: math.min(1, v * 4), child: child),
          ),
          child: Semantics(
            button: true,
            label: tr('Open the parcel'),
            excludeSemantics: true,
            child: Builder(
              builder: (context) => Bounce(
                key: const Key('mission-parcel'),
                onTap: () {
                  final goal = GoalRules.current(ref.read(gameProvider).game!);
                  if (goal != null && goal.done) {
                    GoalCard.take(context, ref, goal);
                  }
                },
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xCCFFE9A8), Color(0x00FFD25A)],
                    ),
                  ),
                  child: const IslandPic('menu_gift', height: 54),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
