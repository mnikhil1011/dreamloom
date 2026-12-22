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
      home: loaded
          ? HomeScreen(animateScene: widget.animateScene)
          : const LoadingScreen(),
    );
  }
}
