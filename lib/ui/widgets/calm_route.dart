import 'package:flutter/widgets.dart';

/// A full page that fades in over the one below.
///
/// Android's own page change slides and fades both pages, so a living
/// scene underneath (the sea, the garden, the town) is drawn through extra
/// layers on every frame of it. That is slow on cheap phones, and over the
/// Sleepsea it crashed the Android 11 to 16 emulators (QA finding 66).
/// Here the page below is left alone and only the new one fades.
class CalmRoute<T> extends PageRouteBuilder<T> {
  CalmRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
}
