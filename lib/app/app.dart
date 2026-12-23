import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/music_service.dart';
import '../ui/screens/home_screen.dart';
import 'game_controller.dart';
import 'theme.dart';

/// Root widget: starts the controller, saves on pause and credits time
/// away on resume.
class DreamloomApp extends ConsumerStatefulWidget {
  const DreamloomApp({super.key, this.animateScene = true});

  /// Turned off in widget tests so frames settle.
  final bool animateScene;

  @override
  ConsumerState<DreamloomApp> createState() => _DreamloomAppState();
}

class _DreamloomAppState extends ConsumerState<DreamloomApp> {
  late final AppLifecycleListener _lifecycle;
  late final MusicLifecycle _music;

  @override
  void initState() {
    super.initState();
    final c = ref.read(gameProvider.notifier);
    c.start();
    _lifecycle = AppLifecycleListener(
      onPause: c.onPause,
      onHide: c.onPause,
      onResume: c.onResume,
    );
    // The music pauses in the background and comes back on resume.
    _music = MusicLifecycle(ref.read(servicesProvider).music)..attach();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _music.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(gameProvider.select((m) => m.loaded));
    return MaterialApp(
      title: 'Dreamloom',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Above the navigator, so sheets and pop-ups follow them too.
      builder: (context, child) => ComfortSettings(child: child!),
      home: loaded
          ? HomeScreen(animateScene: widget.animateScene)
          : const LoadingScreen(),
    );
  }
}

/// The in-game "Reduced motion" and "Larger text" switches, on top of the
/// phone's own settings (1.5).
class ComfortSettings extends ConsumerWidget {
  const ComfortSettings({super.key, required this.child});

  final Widget child;

  static const double largerText = 1.2;

  /// Text never grows past this because of the game's own switch; a phone
  /// set larger than this keeps its size.
  static const double maxScale = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (calm, large) = ref.watch(
      gameProvider.select((m) {
        final st = m.game?.settings;
        return (st?.reducedMotion ?? false, st?.largerText ?? false);
      }),
    );
    final mq = MediaQuery.of(context);
    final now = mq.textScaler.scale(16) / 16;
    return MediaQuery(
      data: mq.copyWith(
        disableAnimations: mq.disableAnimations || calm,
        textScaler: large && now < maxScale
            ? TextScaler.linear((now * largerText).clamp(now, maxScale))
            : mq.textScaler,
      ),
      child: child,
    );
  }
}
