import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../services/audio_service.dart';

/// Something in a scene that answers a finger at once (1.6.2): it sinks
/// while it is held, springs back with a small overshoot, clicks, and the
/// phone ticks when vibration is on.
class Bounce extends ConsumerStatefulWidget {
  const Bounce({
    super.key,
    required this.onTap,
    required this.child,
    this.alignment = Alignment.bottomCenter,
    this.quiet = false,
  });

  /// Null: nothing to do here now; it does not answer.
  final VoidCallback? onTap;
  final Widget child;
  final Alignment alignment;

  /// What the tap does has a sound of its own.
  final bool quiet;

  @override
  ConsumerState<Bounce> createState() => _BounceState();
}

class _BounceState extends ConsumerState<Bounce> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  void _tap() {
    _press(false);
    if (!widget.quiet) {
      final services = ref.read(servicesProvider);
      unawaited(services.audio.play(Sfx.tap));
      if (ref.read(gameProvider).game?.settings.haptics ?? false) {
        unawaited(services.haptics.light());
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final on = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => _press(true) : null,
      onTapCancel: () => _press(false),
      onTap: on ? _tap : null,
      child: AnimatedScale(
        scale: _down ? 0.93 : 1,
        alignment: widget.alignment,
        duration: still
            ? Duration.zero
            : Duration(milliseconds: _down ? 70 : 380),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}
