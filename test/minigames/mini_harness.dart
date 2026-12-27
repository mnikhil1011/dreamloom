import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/device_services.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fixtures.dart';

/// A town with Nightmare Edge open, rich enough to build anything, with
/// the two Edge games built unless [built] is false.
GameState edgeGame({bool built = true, double dreamlight = 1e30}) {
  var g = gameWithLooms(level: 10, helpers: true).copyWith(
    dreamlight: dreamlight,
    unlocked: {...classicUnlocks, 'edge'},
    growth: const GrowthState(town: 20),
  );
  if (built) {
    g = GrowthRules.raise(g, 'game_nightmare_run');
    g = GrowthRules.raise(g, 'game_bottle');
  }
  return g;
}

/// A controller with fake services and a fake clock, without the app.
class MiniHarness {
  MiniHarness(GameState game, {DateTime? at})
    : clock = FakeClock(at ?? t0),
      save = MemorySaveService() {
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          Services.fake(clock: clock, save: save, haptics: haptics),
        ),
      ],
    );
    c.debugSetGame(game);
  }

  final FakeClock clock;
  final MemorySaveService save;
  final haptics = FakeHaptics();
  late final ProviderContainer container;

  GameController get c => container.read(gameProvider.notifier);
  GameState get game => c.game;

  /// Pumps [child] in a themed app with a phone-sized screen.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool reduceMotion = false,
    Size size = const Size(411, 860),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            theme: buildTheme(),
            debugShowCheckedModeBanner: false,
            home: child,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  void dispose() => container.dispose();
}

/// A home page with one button that runs [open] (e.g. opening a sheet).
class Opener extends ConsumerWidget {
  const Opener(this.open, {super.key});

  final void Function(BuildContext, WidgetRef) open;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: Palette.skyTop,
    body: Align(
      alignment: const Alignment(0, -0.85),
      child: FilledButton(
        key: const Key('open'),
        onPressed: () => open(context, ref),
        child: const Text('Open'),
      ),
    ),
  );
}

/// Pumps [n] frames of [ms] each (sheets have periodic timers and gentle
/// loops, so pumpAndSettle would not return).
Future<void> frames(WidgetTester tester, {int n = 10, int ms = 50}) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}
