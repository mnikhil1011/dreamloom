import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../services/music_service.dart';
import '../ui/widgets/idle.dart';
import '../ui/screens/home_screen.dart';
import 'game_controller.dart';
import 'social_controller.dart';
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
    final social = ref.read(socialProvider.notifier);
    unawaited(c.start().then((_) => social.onResume()));
    _lifecycle = AppLifecycleListener(
      onPause: () {
        social.onPause();
        c.onPause();
      },
      onHide: c.onPause,
      onResume: () {
        c.onResume();
        social.onResume();
      },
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
      builder: (context, child) => LanguageHost(
        child: ComfortSettings(child: IdleWatch(child: child!)),
      ),
      home: loaded
          ? HomeScreen(animateScene: widget.animateScene)
          : const LoadingScreen(),
    );
  }
}

/// Loads the player's language (Settings, or the phone's) and redraws
/// every text when it changes.
class LanguageHost extends ConsumerStatefulWidget {
  const LanguageHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LanguageHost> createState() => _LanguageHostState();
}

class _LanguageHostState extends ConsumerState<LanguageHost> {
  String _wanted = 'en';

  @override
  void initState() {
    super.initState();
    I18n.listeners.add(_redraw);
  }

  @override
  void dispose() {
    I18n.listeners.remove(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (!mounted) return;
    void redraw(Element e) {
      e.markNeedsBuild();
      e.visitChildren(redraw);
    }

    context.visitChildElements(redraw);
  }

  Future<void> _load(String language) async {
    if (language == _wanted) return;
    _wanted = language;
    var table = const <String, String>{};
    // English is what the code says already.
    if (language != 'en') {
      try {
        final raw = await rootBundle.loadString(I18n.asset(language));
        table = (jsonDecode(raw) as Map<String, dynamic>).cast();
      } catch (e) {
        debugPrint('No texts for $language: $e');
        return;
      }
    }
    if (mounted && language == _wanted) I18n.use(language, table);
  }

  @override
  Widget build(BuildContext context) {
    final choice = ref.watch(
      gameProvider.select((m) => m.game?.settings.language ?? ''),
    );
    unawaited(
      _load(
        I18n.pick(choice, [
          for (final l in View.of(context).platformDispatcher.locales)
            l.languageCode,
        ]),
      ),
    );
    return widget.child;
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
